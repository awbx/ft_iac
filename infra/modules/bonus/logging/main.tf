# BONUS: log management.
# Two log groups; the CloudWatch agent on every EC2 ships into them.

resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.project}/app"
  retention_in_days = var.retention_days
}

resource "aws_cloudwatch_log_group" "system" {
  name              = "/${var.project}/system"
  retention_in_days = var.retention_days
}
