# Public demo: reset_delay_hours after a change everything goes back to a
# fresh deployment. Set reset_delay_hours to 0 to keep data (and none of this
# is made).

resource "aws_ssm_parameter" "admin_password" {
  #checkov:skip=CKV_AWS_337:The AWS managed SSM key is enough for a demo password that the README publishes.
  count = local.reset ? 1 : 0

  name        = "/${local.name}/admin-password"
  description = "Password the reset gives back to the demo user."
  type        = "SecureString"
  value       = var.admin_password
}

# The reset writes the examples through the function's own code.
data "archive_file" "reset" {
  type             = "zip"
  output_path      = "${path.root}/.build/${local.name}-reset.zip"
  output_file_mode = "0644"

  source {
    content  = file("${path.module}/lambda/reset.py")
    filename = "reset.py"
  }

  source {
    content  = file("${path.module}/lambda/hide_my_email.py")
    filename = "hide_my_email.py"
  }

  source {
    content  = file("${path.module}/lambda/pgp.py")
    filename = "pgp.py"
  }

  source {
    content  = file("${path.module}/seed/seed.json")
    filename = "seed.json"
  }
}

resource "aws_cloudwatch_log_group" "reset" {
  #checkov:skip=CKV_AWS_158:CloudWatch's own encryption is enough for these logs. A customer managed key would add a monthly charge.
  #checkov:skip=CKV_AWS_338:Thirty days is enough for reset logs.
  count = local.reset ? 1 : 0

  name              = "/aws/lambda/${local.name}-reset"
  retention_in_days = 30
}

data "aws_iam_policy_document" "reset" {
  count = local.reset ? 1 : 0

  statement {
    sid       = "Logs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.reset[0].arn}:*"]
  }

  statement {
    sid = "Table"
    actions = [
      "dynamodb:Scan",
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:BatchWriteItem",
    ]
    resources = [aws_dynamodb_table.relay.arn]
  }

  statement {
    sid       = "ListLog"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.mail.arn]
  }

  statement {
    sid       = "Log"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.mail.arn}/${local.messages_prefix}*", "${aws_s3_bucket.mail.arn}/${local.attachments_prefix}*"]
  }

  statement {
    sid = "Users"
    actions = [
      "cognito-idp:ListUsers",
      "cognito-idp:AdminCreateUser",
      "cognito-idp:AdminDeleteUser",
      "cognito-idp:AdminSetUserPassword",
      "cognito-idp:AdminSetUserMFAPreference",
      "cognito-idp:AdminDeleteUserAttributes",
      "cognito-idp:AdminUserGlobalSignOut",
    ]
    resources = [aws_cognito_user_pool.main.arn]
  }

  statement {
    sid       = "DemoPassword"
    actions   = ["ssm:GetParameter"]
    resources = [aws_ssm_parameter.admin_password[0].arn]
  }
}

resource "aws_iam_role" "reset" {
  count = local.reset ? 1 : 0

  name               = "${local.name}-reset"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

resource "aws_iam_role_policy" "reset" {
  count = local.reset ? 1 : 0

  name   = "${local.name}-reset"
  role   = aws_iam_role.reset[0].id
  policy = data.aws_iam_policy_document.reset[0].json
}

resource "aws_lambda_function" "reset" {
  #checkov:skip=CKV_AWS_50:X-Ray is off to keep the demo free.
  #checkov:skip=CKV_AWS_115:Reserved concurrency is left to the account pool.
  #checkov:skip=CKV_AWS_116:A failed reset simply runs again next hour.
  #checkov:skip=CKV_AWS_117:The function only calls public AWS endpoints.
  #checkov:skip=CKV_AWS_173:Environment values are resource names, not secrets.
  #checkov:skip=CKV_AWS_272:Code signing is not used here.
  count = local.reset ? 1 : 0

  function_name = "${local.name}-reset"
  role          = aws_iam_role.reset[0].arn
  runtime       = "python${local.python}"
  architectures = ["arm64"]
  handler       = "reset.handler"
  memory_size   = 256
  timeout       = 300

  filename         = data.archive_file.reset.output_path
  source_code_hash = data.archive_file.reset.output_base64sha256

  environment {
    variables = {
      PYTHON_LAZY_IMPORTS     = local.python_lazy_imports
      DOMAIN                  = local.alias_domains[0]
      DOMAINS                 = join(",", local.alias_domains)
      FORWARD_TO              = var.forward_to
      MAIL_BUCKET             = aws_s3_bucket.mail.id
      MESSAGES_PREFIX         = local.messages_prefix
      ATTACHMENTS_PREFIX      = local.attachments_prefix
      TABLE_NAME              = aws_dynamodb_table.relay.name
      USER_POOL_ID            = aws_cognito_user_pool.main.id
      DEMO_EMAIL              = var.admin_email
      DEMO_PASSWORD_PARAMETER = aws_ssm_parameter.admin_password[0].name
    }
  }

  logging_config {
    log_format = "Text"
    log_group  = aws_cloudwatch_log_group.reset[0].name
  }

  depends_on = [aws_iam_role_policy.reset]
}

# The first examples right away, not only after the first hour.
resource "aws_lambda_invocation" "first_reset" {
  count = local.reset ? 1 : 0

  function_name = aws_lambda_function.reset[0].function_name
  input         = jsonencode({ reason = "deploy" })

  triggers = {
    code = data.archive_file.reset.output_base64sha256
  }

  depends_on = [aws_cognito_user.admin, aws_s3_bucket_policy.mail]
}

# The timer of the reset. Nothing runs on a schedule: the first change through
# the API (arm_reset in the function's code) makes a one-off schedule
# <name>-reset of EventBridge Scheduler, which calls the reset function
# reset_delay_hours later with this role and then deletes itself. A demo that
# nobody changes is not reset, and costs nothing.
locals {
  reset_schedule_name      = "${local.name}-reset"
  reset_function_arn       = "arn:aws:lambda:${local.region}:${local.account_id}:function:${local.name}-reset"
  reset_scheduler_role_arn = "arn:aws:iam::${local.account_id}:role/${local.name}-reset-scheduler"
}

data "aws_iam_policy_document" "reset_scheduler_assume" {
  count = local.reset ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["scheduler.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_iam_role" "reset_scheduler" {
  count = local.reset ? 1 : 0

  name               = "${local.name}-reset-scheduler"
  assume_role_policy = data.aws_iam_policy_document.reset_scheduler_assume[0].json
}

resource "aws_iam_role_policy" "reset_scheduler" {
  count = local.reset ? 1 : 0

  name = "${local.name}-reset-scheduler"
  role = aws_iam_role.reset_scheduler[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "lambda:InvokeFunction"
      Resource = aws_lambda_function.reset[0].arn
    }]
  })
}
