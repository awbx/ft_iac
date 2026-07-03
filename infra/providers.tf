provider "aws" {
  region = local.region

  default_tags {
    tags = local.common_tags
  }
}

# Used only by bonus.tf when var.secondary_region is set.
# Falls back to the primary region (so the alias is always valid) when disabled.
provider "aws" {
  alias  = "secondary"
  region = local.secondary_region != null ? local.secondary_region : local.region

  default_tags {
    tags = local.common_tags
  }
}
