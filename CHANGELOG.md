# Changelog

## v1.11.2

### Changed

- The module is in the Terraform Registry as `Tozapid/hide-my-email/aws`, and the repository is renamed to `terraform-aws-hide-my-email`, the name the Registry takes. A site takes the module as `source = "Tozapid/hide-my-email/aws"` with `version = "X.Y.Z"` instead of `git::…?ref=vX.Y.Z`; the old address of the repository still redirects, so a site on a git source keeps working.
- `releases_repository` defaults to `Tozapid/terraform-aws-hide-my-email`, and the link to the source on the page goes there.

## v1.11.1

### Fixed

- The release of a version is the tag `v1.11.1`, as the entry of this changelog writes it; the latest releases before it went out as tags without the `v`, such as `1.11.0`, and stay so. Settings → Version lists the releases of both kinds.

## v1.11.0

### Changed

- The functions run on Python 3.15 with lazy imports (PEP 810, `PYTHON_LAZY_IMPORTS=all`): a module loads when it is first used, so a cold start skips what the request does not need.

## v1.10.0

### Changed

- The demo is reset six hours after the first change instead of every hour, and not at all while nobody changes anything: most hours of a demo cost nothing now. The first change through the API (any request but a read that succeeds) makes a one-off schedule `<name>-reset` of EventBridge Scheduler, which calls the reset function `reset_delay_hours` later with the role `<name>-reset-scheduler` and then deletes itself; while it waits, further changes make none. The EventBridge rule of the hourly reset is gone. `reset_schedule` became `reset_delay_hours`, a number of hours (`0`, the default, no reset; `6` in the demo).
- The sign-in page of the demo says when it goes back to the start: six hours after a change.

## v1.9.1

### Removed

- `demo/moved.tf`: the state of the demo already keeps its resources under `module.hide`. A site that still has the resources at the top of its state moves them in its own root module before taking this version.

## v1.9.0

### Changed

- The repository is a Terraform module: the root makes no providers and no backend (the caller passes `aws` and `aws.global`), and a relay is a module call pinned to a release tag, `git::https://github.com/Tozapid/Hide-My-Email.git?ref=vX.Y.Z`; a newer version of a relay is a newer `ref`. The public demo is a call of the module in `demo/`, which the CI deploys (`working_directory: demo`); `demo/moved.tf` moves its resources under `module.hide` in the state, the distribution under `module.hide.module.site`. The defaults are those of production (`demo = false`, no reset, no limits); `name`, `forward_to` and `admin_email` have none. The region comes from the provider, the tags from its `default_tags`; the zips of the function and the layer are built in `.build/` of the root module. `examples/production.tfvars` became `examples/production/main.tf`.
- With domains, the invitation of Cognito names the address of the page at the first domain.
- Phones: fields have 16 px text on a touch screen, so an iPhone no longer zooms into the page when one takes the focus, and a dialog fits the visible screen (`100dvh`).

### Added

- `mail_bucket_name`: the name of the mail bucket, for a stack whose bucket had a name of its own before (empty: `<name>-mail-<account id>`).
- Output `site_url`: the address of the page at the first domain, or at its CloudFront address without domains.

## v1.8.0

### Added

- Domains for mail only: a domain of `domains` with `mail_only = true` gets only its MX record, for a domain whose SES identity with DKIM, MAIL FROM and DMARC another stack already makes (an apex domain with a site of its own, say). It has no page, certificate or identity here; aliases on it are made on the page like on the others. The first domain keeps the page and cannot be mail only.
- CloudFront access logs, optional: with `access_logs_bucket` set, the standard logs (v2) of each distribution of the page go to that bucket under `cloudfront/<name>/` (the demo) or `cloudfront/<name>-<domain with dashes>/` as JSON lines, for an overview of the account such as [account-serverless-aws](https://github.com/Tozapid/account-serverless-aws) to read. The CI passes the repository variable `ACCESS_LOGS_BUCKET`; unset, there are none.

## v1.7.1

### Fixed

- The addy.io apps could not sign out: `POST /api/auth/logout` met the Cognito authorizer of `/api/*` and got 401, and the apps leave only on a 204. `/api/auth/*` has its own route without Cognito; signing out answers 204 and revokes the key the app holds. Signing in by password (`/api/auth/login`) answers 422: the apps take an API key.

## v1.7.0

### Added

- More of the addy.io API, for its apps: an alias's sender name (`PATCH /aliases/<name>` with `from_name`), its forwarding address (`POST /alias-recipients`), bulk actions (`POST /aliases/{get,activate,deactivate,pin,unpin,delete,forget,recipients,restore,labels}/bulk`) and `DELETE /aliases/<name>/forget`.
- Recipients through the API: add one (`POST /recipients`; SES mails a confirmation link while the account is in the sandbox), give it a description (`PATCH /recipients/<address>`), send the link again (`POST /recipients/email/resend`) and delete one no alias uses (`DELETE /recipients/<address>`). Added recipients are kept in the table (`RECIPIENT`) and offered as forwarding addresses; the demo caps them with `max_relays`.
- `GET /domains` and `GET /domains/<domain>`: the alias domains, read-only.
- What this relay does not have (recipient encryption and permissions, own domains and usernames, rules, blocklist, labels, restoring) answers 422 with a message the apps show, not 404. Only the forwarding address of an alias may reply, so its recipients are always "attached only".

### Fixed

- The addy.io apps for Android and iOS could not sign in: they ask for `GET /api/v1/account-details`, which answered "Not Found". The API now has `/account-details`, `/api-token-details` and `/app-version` (it reports addy.io 1.7.3, the oldest server the current apps accept), and answers the lists of things this relay does not have (`/usernames`, `/domains`, `/rules`, `/failed-deliveries`, `/blocklist`, `/account-notifications`) with empty lists.
- The iOS app decodes strictly and failed on null where it wants a value (`DecodingError.valueNotFound … data.default_username_id`). Fields it needs are always there now: `default_username_id`, an alias's `user_id` and `attached_recipients_only`, every field of a recipient, `meta.links` and `meta.path` of a page. `GET /api/v1/recipients/<address>` answers the default recipient the app loads at start. Times come as addy.io writes them, `YYYY-MM-DD HH:MM:SS`.

## v1.6.1

### Changed

- A `CHANGELOG.md` entry no longer needs a date: `## v1.4.1`, `## v1.4.1 — 2026-10-12` and `## v1.4.1 — a title` all work. GitHub dates the release itself.

## v1.6.0 — 2026-10-12

### Added

- Settings → Version: the version of the site and the releases of the demo repository that came after it, with their notes. The API reads them from the Atom feed of the GitHub releases (`GET /api/version`) and keeps them an hour.
- Versions: every entry of this changelog starts with `vX.Y.Z`. After `main` is deployed, CI makes the tag and the GitHub release of the newest entry if it is not out yet. The site takes its version from the newest entry when it is deployed; `releases_repository` names the repository to compare with.

## v1.5.0 — 2026-10-12

### Added

- Everything SES sends is signed with OpenPGP (PGP/MIME `multipart/signed`): replies and new messages by the key of the alias, forwarded mail by the key of the relay address it comes from. Ed25519 keys with the address as the user id and no expiry, derived from the secret `/<name>/pgp-secret` (`pgp.tf`, `prevent_destroy`) and never stored; the alias keeps only the time its key was made. Parts a sender signed or encrypted are forwarded as they are.
- Web Key Directory on every domain: `/.well-known/openpgpkey/policy` and `/hu/<hash>` (by `?l=` or by the hash alone), through a CloudFront path and a public API Gateway route.
- The dialog of an alias shows its key: fingerprint, WKD link, "Download key (.asc)". API: `GET /api/aliases/<name>/key`.
- Settings → PGP switches the signatures off and on (`PUT /api/settings/pgp`); WKD stays. The variable `pgp_enabled` (`true`) removes PGP altogether, all but the secret.
- Tests check the keys and signatures with GnuPG; without `cryptography` they are skipped.

### Changed

- The `cryptography` package comes in the Lambda layer `<name>-cryptography`, built while planning by `lambda/build_layer.py` (provider `hashicorp/external`); `hashicorp/random` makes the secret. The deploy role needs the Lambda layers of the prefix, and the planner Python 3 with access to PyPI.

## v1.4.0 — 2026-10-12

### Added

- Correspondents in the dialog of an alias: everyone with a reply address for it, who wrote or was added. Adding one makes their reply address at once; mail to it from the forwarding address goes to them from the alias, so a conversation can start from your mail client. API: `GET /api/aliases/<name>/relays`, `POST /api/relays`, `DELETE /api/relays/<reply address>`.
- A new plain text message from the page (`POST /api/messages`): from an alias to anyone; the recipient becomes a correspondent, the message goes to the log.
- Without mail (the demo) correspondents can still be added, nothing is sent: the buttons to write are hidden and the API answers `mail_disabled`. `max_relays` (200) caps the correspondents visitors add.

### Changed

- "Two-step sign-in" is called two-factor authentication everywhere, as on the page.

## v1.3.0 — 2026-10-12

### Changed

- `.terraform.lock.hcl` is no longer kept in the repository (it is in `.gitignore`): `terraform init` takes the newest AWS provider within the constraint in `terraform.tf`.

## v1.2.0 — 2026-10-11

### Added

- Deploy from a branch: a manual run of the workflow applies the branch it was started from, not only `main`, over the same demo site; the run summary names the branch and warns that the next push to `main` replaces it. Applies from different branches wait for each other.

### Changed

- The page: one design shared with the sibling projects (Hide My Email, the box inventory and the wiki): the same block of variables and components opens `web/styles.css` in all three and is kept identical — an indigo accent, system fonts, rounded cards, fields, buttons, dialogs, settings, tables and toasts. Light and dark themes follow the system setting. The sign-in card has the logo, the demo note above the fields, and the source link beside the language menu; the top bar shows the logo and switches Addresses and Messages with a segmented control.
- New favicon and BIMI logo in the shared style: a white envelope on indigo.
- CI: the jobs moved to the shared reusable workflow of [Tozapid/demo-ci-cd-skeleton](https://github.com/Tozapid/demo-ci-cd-skeleton); `.github/workflows/terraform.yml` is a short caller, the same in all three projects. The Lambda tests run by discovery (`*_test.py`), the page tests run where `tests/web` exists, the state key is `<repository>/terraform.tfstate`.
- `main` is protected: changes go through pull requests, merged by squash once the checks `ci / Terraform format and validate`, `ci / Lambda tests` and `ci / Frontend tests` pass; merged branches are deleted.
- Settings in tabs (Password, Two-factor authentication, Language, API keys; the demo shows only the last two), opened by a Settings button in the top bar, with Sign out as its own button beside it, as in the box inventory and the wiki. The account menu is gone.

### Fixed

- Narrow screens: the address statistics wrap instead of running off the row, the search takes the full width.

## v1.1.0 — 2026-10-11

### Added

- README: a comparison table with icons against other alternatives (hosted alias services such as Apple Hide My Email, SimpleLogin and addy.io), what running it yourself gives (own domain, nobody in the middle, encryption, a small attack surface) and what the services do better. PGP encryption of forwarded mail is marked as planned.

## v1.0.0 — 2026-10-11

### Added

- Disposable aliases on own domains with forwarding through SES, replies from the alias through relay addresses that show the sender (`office_at_shop_example_<code>@…`), and a message log with attachments served by CloudFront behind a signed cookie.
- Web page on S3 and CloudFront, one distribution per domain (module `site/`), Cognito sign-in with optional TOTP, interface in English, Russian, French and Italian.
- addy.io-compatible API for the Bitwarden username generator and the addy.io browser extension, with personal API keys stored as hashes.
- Test environment by default: no mail and no domain, the page on its CloudFront address, a published demo sign-in, an hourly reset to the examples of `seed/seed.json`, caps on aliases and keys. Production by listing domains (`examples/production.tfvars`).
- GitHub Actions deploy with OIDC: no AWS keys, a role trusted only by the `demo` environment.
