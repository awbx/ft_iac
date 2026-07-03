# Knobs you can tweak in terraform.tfvars.

# --- mandatory ---

variable "project" {
  type        = string
  default     = "ft-iac"
  description = "Name prefix for every AWS resource we create."
}

variable "region" {
  type        = string
  default     = "EU"
  description = "Friendly region name. See locals.tf for the EU/US/AS map."
}

variable "size" {
  type        = string
  default     = "small"
  description = "Friendly capacity preset: small | medium | large. See locals.tf."
}

variable "alert_email" {
  type        = string
  description = "Email that gets the CloudWatch alarms via SNS."
}

variable "asg_min" {
  type    = number
  default = 2
}

variable "asg_max" {
  type    = number
  default = 4
}

variable "asg_desired" {
  type    = number
  default = 2
}

# --- bonus toggles ---
# Default null = OFF. Set both domain_name + hosted_zone_id to enable HTTPS.
# Set secondary_region to deploy a second copy of the app in another region (~doubles cost).

variable "domain_name" {
  type        = string
  default     = null
  description = "BONUS: e.g. todo.example.com. Requires hosted_zone_id."
}

variable "hosted_zone_id" {
  type        = string
  default     = null
  description = "BONUS: Route53 hosted zone ID for domain_name."
}

variable "secondary_region" {
  type        = string
  default     = null
  description = "BONUS: friendly name of a second region (e.g. \"US\"). Doubles cost."
}
