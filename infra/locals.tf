# Friendly-name → AWS-name lookup tables. The subject requires that operators
# pick "EU" / "small" rather than "eu-west-3" / "t3.micro", so we translate here.

locals {
  region_map = {
    EU = "eu-west-3"
    US = "us-east-1"
    AS = "ap-southeast-1"
  }

  size_map = {
    small  = { ec2 = "t3.micro", rds = "db.t4g.micro", rds_storage_gb = 20 }
    medium = { ec2 = "t3.small", rds = "db.t4g.small", rds_storage_gb = 50 }
    large  = { ec2 = "t3.medium", rds = "db.t4g.medium", rds_storage_gb = 100 }
  }

  region           = local.region_map[var.region]
  secondary_region = var.secondary_region != null ? local.region_map[var.secondary_region] : null
  size             = local.size_map[var.size]

  # Bonus feature flags — derived from variables so we don't repeat the conditions everywhere.
  https_enabled       = var.domain_name != null && var.hosted_zone_id != null
  multiregion_enabled = var.secondary_region != null
  geo_routing_enabled = local.https_enabled && local.multiregion_enabled

  common_tags = {
    Project   = var.project
    ManagedBy = "terraform"
  }
}
