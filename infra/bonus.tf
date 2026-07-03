# BONUS deployments — turned on by setting variables in terraform.tfvars.
# All blocks here use `count = ... ? 1 : 0`, so when the toggle is off they vanish.
#
#   var.domain_name + var.hosted_zone_id  → HTTPS on primary ALB
#   var.secondary_region                  → second copy of the app in another region
#   both                                  → Route53 latency routing across both regions

# ============================================================================
# HTTPS for the primary ALB
# ============================================================================

module "dns_primary" {
  count          = local.https_enabled ? 1 : 0
  source         = "./modules/bonus/dns"
  domain_name    = var.domain_name
  hosted_zone_id = var.hosted_zone_id
  alb_dns_name   = module.alb.dns_name
  alb_zone_id    = module.alb.zone_id
}

resource "aws_lb_listener" "https_primary" {
  count             = local.https_enabled ? 1 : 0
  load_balancer_arn = module.alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = module.dns_primary[0].certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = module.alb.target_group_arn
  }
}

# ============================================================================
# Secondary region — full app stack (no DB, no secrets — those stay primary)
# ============================================================================

module "secondary_network" {
  count   = local.multiregion_enabled ? 1 : 0
  source  = "./modules/mandatory/network"
  project = var.project
  providers = {
    aws = aws.secondary
  }
}

module "secondary_alb" {
  count             = local.multiregion_enabled ? 1 : 0
  source            = "./modules/mandatory/alb"
  project           = var.project
  vpc_id            = module.secondary_network[0].vpc_id
  public_subnet_ids = module.secondary_network[0].public_subnet_ids
  alb_sg_id         = module.secondary_network[0].alb_sg_id
  providers = {
    aws = aws.secondary
  }
}

module "secondary_logging" {
  count   = local.multiregion_enabled ? 1 : 0
  source  = "./modules/bonus/logging"
  project = var.project
  providers = {
    aws = aws.secondary
  }
}

# Secondary EC2s connect cross-region to the primary RDS — slow but simple.
# Secrets are fetched cross-region too (the IAM role allows it; aws cli uses the ARN's region).
module "secondary_compute" {
  count              = local.multiregion_enabled ? 1 : 0
  source             = "./modules/mandatory/compute"
  project            = var.project
  vpc_id             = module.secondary_network[0].vpc_id
  subnet_ids         = module.secondary_network[0].public_subnet_ids
  app_sg_id          = module.secondary_network[0].app_sg_id
  instance_type      = local.size.ec2
  asg_min            = var.asg_min
  asg_max            = var.asg_max
  asg_desired        = var.asg_desired
  target_group_arn   = module.secondary_alb[0].target_group_arn
  db_endpoint        = module.database.endpoint
  db_secret_arn      = module.secrets.db_secret_arn
  app_secret_arn     = module.secrets.app_secret_arn
  app_log_group_name = module.secondary_logging[0].app_log_group_name
  providers = {
    aws = aws.secondary
  }
}

module "secondary_monitoring" {
  count                   = local.multiregion_enabled ? 1 : 0
  source                  = "./modules/mandatory/monitoring"
  project                 = "${var.project}-secondary"
  alert_email             = var.alert_email
  asg_name                = module.secondary_compute[0].asg_name
  alb_arn_suffix          = module.secondary_alb[0].arn_suffix
  target_group_arn_suffix = module.secondary_alb[0].target_group_arn_suffix
  db_identifier           = module.database.identifier
  providers = {
    aws = aws.secondary
  }
}

# HTTPS on the secondary ALB (only when both HTTPS and multi-region are on).
module "dns_secondary" {
  count          = local.geo_routing_enabled ? 1 : 0
  source         = "./modules/bonus/dns"
  domain_name    = var.domain_name
  hosted_zone_id = var.hosted_zone_id
  alb_dns_name   = module.secondary_alb[0].dns_name
  alb_zone_id    = module.secondary_alb[0].zone_id
  providers = {
    aws = aws.secondary
  }
}

resource "aws_lb_listener" "https_secondary" {
  count             = local.geo_routing_enabled ? 1 : 0
  load_balancer_arn = module.secondary_alb[0].arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = module.dns_secondary[0].certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = module.secondary_alb[0].target_group_arn
  }

  provider = aws.secondary
}

# Latency-based DNS routing across both regions (replaces the simple A record from dns_primary).
module "geo" {
  count                  = local.geo_routing_enabled ? 1 : 0
  source                 = "./modules/bonus/geo"
  domain_name            = var.domain_name
  hosted_zone_id         = var.hosted_zone_id
  primary_region         = local.region
  primary_alb_dns_name   = module.alb.dns_name
  primary_alb_zone_id    = module.alb.zone_id
  secondary_region       = local.secondary_region
  secondary_alb_dns_name = module.secondary_alb[0].dns_name
  secondary_alb_zone_id  = module.secondary_alb[0].zone_id
}
