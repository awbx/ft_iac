# BONUS: automated database backups via AWS Backup.
# Daily snapshot of the RDS instance, kept for 14 days. Restore from the AWS Backup console.

resource "aws_backup_vault" "this" {
  name = "${var.project}-vault"
}

resource "aws_backup_plan" "daily" {
  name = "${var.project}-daily"

  rule {
    rule_name         = "daily"
    target_vault_name = aws_backup_vault.this.name
    schedule          = var.schedule

    lifecycle {
      delete_after = var.retention_days
    }
  }
}

# Role that AWS Backup assumes to take + delete snapshots.
resource "aws_iam_role" "backup" {
  name_prefix = "${var.project}-backup-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "backup.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_backup_selection" "db" {
  iam_role_arn = aws_iam_role.backup.arn
  name         = "${var.project}-db"
  plan_id      = aws_backup_plan.daily.id
  resources    = [var.db_arn]
}
