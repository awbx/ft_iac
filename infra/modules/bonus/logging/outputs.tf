output "app_log_group_name" {
  value = aws_cloudwatch_log_group.app.name
}

output "system_log_group_name" {
  value = aws_cloudwatch_log_group.system.name
}

output "app_log_group_arn" {
  value = aws_cloudwatch_log_group.app.arn
}

output "system_log_group_arn" {
  value = aws_cloudwatch_log_group.system.arn
}
