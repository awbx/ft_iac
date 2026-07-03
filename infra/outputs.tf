output "app_url" {
  value       = local.https_enabled ? "https://${var.domain_name}" : "http://${module.alb.dns_name}"
  description = "Open this in a browser."
}

output "primary_alb_dns_name" {
  value = module.alb.dns_name
}

output "secondary_alb_dns_name" {
  value       = local.multiregion_enabled ? module.secondary_alb[0].dns_name : null
  description = "BONUS: only set when secondary_region is configured."
}

output "artifact_bucket_primary" {
  value       = module.compute.artifact_bucket_name
  description = "Upload web-app.tgz here for the primary region."
}

output "artifact_bucket_secondary" {
  value       = local.multiregion_enabled ? module.secondary_compute[0].artifact_bucket_name : null
  description = "BONUS: upload the same artifact here for the secondary region."
}

output "dashboard_url" {
  value       = module.monitoring.dashboard_url
  description = "CloudWatch dashboard with ALB / app / RDS metrics."
}

output "chaos_experiment_id" {
  value       = module.chaos.experiment_template_id
  description = "Run with: aws fis start-experiment --experiment-template-id <this>"
}
