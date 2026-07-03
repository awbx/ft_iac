variable "project" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets to launch instances into."
}

variable "app_sg_id" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "asg_min" {
  type = number
}

variable "asg_max" {
  type = number
}

variable "asg_desired" {
  type = number
}

variable "target_group_arn" {
  type = string
}

variable "db_endpoint" {
  type = string
}

variable "db_secret_arn" {
  type = string
}

variable "app_secret_arn" {
  type = string
}

variable "app_log_group_name" {
  type        = string
  description = "CloudWatch log group for app/system logs (from logging module)."
}
