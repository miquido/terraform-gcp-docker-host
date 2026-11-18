variable "project_id" {
  type = string
}

variable "project" {
  type    = string
  default = "example"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "region" {
  type    = string
  default = "europe-west1"
}

variable "zone" {
  type    = string
  default = "europe-west1-b"
}

variable "domain" {
  description = "Base domain; must be inside the Cloud DNS zone dns_zone_name."
  type        = string
}

variable "dns_zone_name" {
  description = "Existing Cloud DNS managed zone that contains the domain."
  type        = string
}

variable "ssh_public_keys" {
  type = list(string)
}

variable "ssh_ip_range" {
  type = string
}

variable "acme_email" {
  type = string
}

variable "oidc_jwks_url" {
  type = string
}

variable "oidc_audience" {
  type = string
}

variable "oidc_expected_subs" {
  type = list(string)
}

variable "ip_allowlist" {
  type = string
}
