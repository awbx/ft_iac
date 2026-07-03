variable "project" {
  type = string
}

variable "db_arn" {
  type = string
}

variable "schedule" {
  type        = string
  default     = "cron(0 3 * * ? *)"
  description = "Daily at 03:00 UTC."
}

variable "retention_days" {
  type    = number
  default = 14
}
