output "db_secret_arn" {
  value = aws_secretsmanager_secret.db_password.arn
}

output "app_secret_arn" {
  value = aws_secretsmanager_secret.app_session.arn
}

output "db_password" {
  value     = random_password.db.result
  sensitive = true
}
