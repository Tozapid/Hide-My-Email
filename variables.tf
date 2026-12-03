variable "name" {
  type        = string
  description = "Prefix of every resource name, such as hide-my-email; bucket names add the account id."
}

variable "demo" {
  type        = bool
  default     = false
  description = "Public demo: the sign-in screen shows and fills in the demo sign-in, the account settings hide the password and two-factor authentication, point-in-time recovery is off and a destroy takes the mail bucket along."
}

variable "domains" {
  type = list(object({
    name         = string
    route53_zone = optional(string)
    mail_only    = optional(bool, false)
  }))
  default     = []
  description = "Alias domains; the first is the default. Each gets mail (SES receiving and sending) and the page with a certificate of its own. With route53_zone the stack writes the DNS records into that zone; without it they are in the output dns_records. mail_only: a domain for mail only, whose SES identity (DKIM, MAIL FROM, DMARC) another stack makes; it gets only its MX record, no page and no identity of its own. Empty: no mail, the page on the CloudFront address (the demo)."

  validation {
    condition     = length(var.domains) == 0 || !var.domains[0].mail_only
    error_message = "The first domain, the default, has the page: it cannot be mail_only."
  }
}

variable "demo_domain" {
  type        = string
  default     = "hide.example.com"
  description = "Domain the aliases show while domains is empty. Nothing is received there."
}

variable "forward_to" {
  type        = string
  description = "Personal address that receives the mail of aliases without an address of their own, and the only one allowed to reply for them."

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.forward_to))
    error_message = "forward_to has to be an email address."
  }
}

variable "verify_forward_to" {
  type        = bool
  default     = false
  description = "Make an SES identity for forward_to, so that AWS mails it a verification link. Needed while the SES account is in the sandbox; only with mail."
}

variable "admin_email" {
  type        = string
  description = "Sign-in of the first user. Self sign-up is off; more users are added in the Cognito console."
}

variable "admin_password" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Permanent password of the first user, published in the demo and put back by the reset. Empty: Cognito mails admin_email a temporary password instead."
}

variable "password_min_length" {
  type        = number
  default     = 12
  description = "Minimum password length; letters of both cases, a digit and a symbol are required too."
}

variable "reset_delay_hours" {
  type        = number
  default     = 0
  description = "Hours after the first change through the API that the demo goes back to its initial state: aliases, keys and the message log are wiped and the examples of seed/seed.json written again, the first user gets admin_password back and other users go. 0, the default, turns the reset off. Nothing runs on a schedule: a demo nobody changes is not reset."

  validation {
    condition     = var.reset_delay_hours >= 0
    error_message = "reset_delay_hours is a number of hours, 0 for no reset."
  }
}

variable "max_aliases" {
  type        = number
  default     = 0
  description = "Most aliases at once; 0, the default, for no limit. Keeps a public demo small."
}

variable "max_tokens" {
  type        = number
  default     = 0
  description = "Most API keys at once; 0, the default, for no limit."
}

variable "max_relays" {
  type        = number
  default     = 0
  description = "Most correspondents (reply addresses) a visitor can add on the page; 0, the default, for no limit."
}

variable "mail_bucket_name" {
  type        = string
  default     = ""
  description = "Name of the mail bucket; empty: <name>-mail-<account id>. For a stack whose bucket had another name before."
}

variable "mail_retention_days" {
  type        = number
  default     = 30
  description = "Days received messages stay under incoming/. The message log is kept until it is deleted on the page."
}

variable "pgp_enabled" {
  type        = bool
  default     = true
  description = "OpenPGP: the signatures of what the aliases send, the key on the page, the switch of the signatures in the settings and the Web Key Directory with its route and CloudFront path, and the cryptography layer. Off, there is none of it. The secret the keys come from stays (pgp.tf), so turning it back on gives every alias the same key."
}

variable "access_logs_bucket" {
  type        = string
  default     = ""
  description = "Bucket that the standard logs (v2) of the distributions of the page go to, under cloudfront/<name>/ (the demo) or cloudfront/<name>-<domain with dashes>/, such as the logs_bucket of an overview of the account (Tozapid/terraform-aws-account-serverless). Its policy has to let delivery.logs.amazonaws.com write there. Empty: no access logs."
}

variable "releases_repository" {
  type        = string
  default     = "Tozapid/terraform-aws-hide-my-email"
  description = "GitHub repository (owner/name) whose releases the settings compare the version of the site with. Empty turns the check off."
}
