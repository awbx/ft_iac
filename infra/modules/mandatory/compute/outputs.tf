output "asg_name" {
  value = aws_autoscaling_group.app.name
}

output "instance_role_name" {
  value = aws_iam_role.instance.name
}

output "artifact_bucket_name" {
  value = aws_s3_bucket.artifacts.id
}
