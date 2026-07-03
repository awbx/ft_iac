variable "domain_name" {
  type = string
}

variable "hosted_zone_id" {
  type = string
}

variable "primary_region" {
  type = string
}

variable "primary_alb_dns_name" {
  type = string
}

variable "primary_alb_zone_id" {
  type = string
}

variable "secondary_region" {
  type = string
}

variable "secondary_alb_dns_name" {
  type = string
}

variable "secondary_alb_zone_id" {
  type = string
}
