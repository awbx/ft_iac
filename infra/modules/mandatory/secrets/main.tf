# Generate strong values in Terraform and store them in Secrets Manager.
# The repo never sees the values; state lives in HCP Terraform (encrypted at rest).
# EC2 instances fetch the values at boot via IAM (no plaintext in user-data).

resource "random_password" "db" {
  length           = 32
  special          = true
  override_special = "!#%&*()-_=+[]{}<>:?"
}

resource "random_password" "session" {
  length  = 64
  special = false # safe in HTTP headers / cookies
}

resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${var.project}/db-password"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = random_password.db.result
}

resource "aws_secretsmanager_secret" "app_session" {
  name                    = "${var.project}/app-session"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "app_session" {
  secret_id     = aws_secretsmanager_secret.app_session.id
  secret_string = random_password.session.result
}
