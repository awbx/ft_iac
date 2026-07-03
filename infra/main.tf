# PRIMARY REGION — mandatory deployment + always-on bonuses (logging, backup, chaos, dashboard).
# Conditional bonuses (HTTPS, multi-region, latency routing) live in bonus.tf.
#
#   secrets   → random DB password + SM containers
#   network   → VPC, subnets, security groups
#   logging   → CloudWatch log groups
#   database  → RDS MySQL
#   alb       → load balancer + target group
#   compute   → EC2 ASG running the app
#   monitoring → SNS email alerts + CloudWatch alarms + dashboard
#   backup    → AWS Backup plan for the DB
#   chaos     → AWS FIS template that kills a random EC2 to verify HA

module "secrets" {
  source  = "./modules/mandatory/secrets"
  project = var.project
}

module "network" {
  source  = "./modules/mandatory/network"
  project = var.project
}

module "logging" {
  source  = "./modules/bonus/logging"
  project = var.project
}

module "database" {
  source             = "./modules/mandatory/database"
  project            = var.project
  vpc_id             = module.network.vpc_id
  private_subnet_ids = module.network.private_subnet_ids
  app_sg_id          = module.network.app_sg_id
  instance_class     = local.size.rds
  allocated_storage  = local.size.rds_storage_gb
  db_password        = module.secrets.db_password
}

module "alb" {
  source            = "./modules/mandatory/alb"
  project           = var.project
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.network.alb_sg_id
}

module "compute" {
  source             = "./modules/mandatory/compute"
  project            = var.project
  vpc_id             = module.network.vpc_id
  subnet_ids         = module.network.public_subnet_ids
  app_sg_id          = module.network.app_sg_id
  instance_type      = local.size.ec2
  asg_min            = var.asg_min
  asg_max            = var.asg_max
  asg_desired        = var.asg_desired
  target_group_arn   = module.alb.target_group_arn
  db_endpoint        = module.database.endpoint
  db_secret_arn      = module.secrets.db_secret_arn
  app_secret_arn     = module.secrets.app_secret_arn
  app_log_group_name = module.logging.app_log_group_name
}

module "monitoring" {
  source                  = "./modules/mandatory/monitoring"
  project                 = var.project
  alert_email             = var.alert_email
  asg_name                = module.compute.asg_name
  alb_arn_suffix          = module.alb.arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  db_identifier           = module.database.identifier
}

module "backup" {
  source  = "./modules/bonus/backup"
  project = var.project
  db_arn  = module.database.arn
}

module "chaos" {
  source   = "./modules/bonus/chaos"
  project  = var.project
  asg_name = module.compute.asg_name
}
