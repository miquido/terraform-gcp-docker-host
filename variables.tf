variable "project_id" {
  description = "GCP project the host's resources are created in."
  type        = string
}

variable "project" {
  description = "Used in resource names and labels."
  type        = string
}

variable "environment" {
  description = "Used in resource names and labels."
  type        = string
}

variable "region" {
  description = "GCP region, e.g. europe-west1."
  type        = string
}

variable "zone" {
  description = "Zone of the VM and the data disk (they must match), e.g. europe-west1-b."
  type        = string
}

variable "network" {
  description = "VPC network (self link or name) the firewall rules are created in."
  type        = string
}

variable "subnetwork" {
  description = "Subnetwork (self link or name) the VM's network interface is placed in."
  type        = string
}

variable "machine_type" {
  description = "Machine type. e2-small (2 shared vCPU, 2 GB) runs a small stack."
  type        = string
  default     = "e2-small"
}

variable "admin_username" {
  description = "Login user on the VM."
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_keys" {
  description = "SSH public keys of the admin user (added through instance metadata; OS Login is turned off)."
  type        = list(string)

  validation {
    condition     = length(var.ssh_public_keys) > 0
    error_message = "At least one SSH public key is required."
  }
}

variable "ssh_ip_range" {
  description = "CIDR allowed SSH access."
  type        = string
}

variable "root_volume_size" {
  description = "Boot disk size in GB."
  type        = number
  default     = 30
}

variable "data_volume_size" {
  description = "Data disk size in GB (mounted at /mnt/data)."
  type        = number
  default     = 32
}

variable "data_volume_type" {
  description = "Persistent disk type of the data disk (pd-standard, pd-balanced, pd-ssd)."
  type        = string
  default     = "pd-balanced"
}

variable "enable_disk_snapshots" {
  description = "Take daily snapshots of the data disk with a snapshot schedule (resource policy)."
  type        = bool
  default     = true
}

variable "disk_snapshot_retention_days" {
  description = "Number of days to keep the daily data disk snapshots."
  type        = number
  default     = 14
}

variable "disk_snapshot_time" {
  description = "UTC start time (HH:MM, on the hour is not required) of the daily data disk snapshot."
  type        = string
  default     = "23:45"
}

variable "data_volume_snapshot" {
  description = "Snapshot (name or self link) to create the data disk from, e.g. to restore after losing the host. Only read when the disk is created (`tofu apply -replace=...google_compute_disk.data`); changing it on an existing disk does nothing."
  type        = string
  default     = null
}

variable "domain" {
  description = "Base domain (e.g. dmc.example.com). A wildcard certificate is issued for *.domain."
  type        = string
}

variable "dns_zone_name" {
  description = "Name of the Cloud DNS managed zone that contains `domain` (the zone itself or a parent of it). The VM's service account gets DNS administration on it (for the ACME DNS-01 challenge)."
  type        = string
}

variable "dns_zone_project" {
  description = "Project of the Cloud DNS zone. Defaults to project_id."
  type        = string
  default     = null
}

variable "create_apex_record" {
  description = "Create the A record for the apex of domain. The wildcard record is always created."
  type        = bool
  default     = true
}

variable "acme_email" {
  description = "Email for Let's Encrypt ACME registration."
  type        = string
}

variable "oidc_jwks_url" {
  description = "JWKS URL for docker-compose-runner OIDC authentication."
  type        = string
}

variable "oidc_audience" {
  description = "Expected OIDC audience for docker-compose-runner."
  type        = string
}

variable "oidc_expected_subs" {
  description = "List of expected OIDC subjects for docker-compose-runner."
  type        = list(string)
}

variable "ip_allowlist" {
  description = "CIDR range allowed to access the docker-compose-runner endpoint."
  type        = string
}

variable "docker_compose_runner_image" {
  description = "Docker image for the docker-compose-runner service."
  type        = string
  default     = "ghcr.io/miquido/gitlab-docker-compose-host:v1.4.2"
}

variable "docker_prune_schedule" {
  description = "Cron schedule for Docker image pruning via Ofelia. Empty string disables it."
  type        = string
  default     = "0 3 * * *"
}

variable "enable_autoheal" {
  description = "Restart containers Docker reports as unhealthy (only those labelled autoheal=true)."
  type        = bool
  default     = false
}

variable "enable_registry" {
  description = "Run a docker registry on the host (registry.<domain>) with generated basic-auth credentials."
  type        = bool
  default     = true
}

variable "registry_username" {
  description = "User of the built-in registry."
  type        = string
  default     = ""
}

variable "registry_password" {
  description = "Password of the built-in registry. Empty = generated."
  type        = string
  default     = ""
  sensitive   = true
}

variable "registry_htpasswd" {
  description = "htpasswd entries (bcrypt) for the built-in registry. Empty = derived from registry_username/registry_password."
  type        = string
  default     = ""
  sensitive   = true
}

variable "postgres_ingress_cidr_blocks" {
  description = "CIDR blocks allowed to reach port 5432 (Traefik's TLS-routed Postgres entrypoint). [] = port closed."
  type        = list(string)
  default     = []
}

variable "walg_backup_retention_days" {
  description = "Days to keep WAL-G backups in the bucket before automatic deletion."
  type        = number
  default     = 30
}

variable "walg_bucket_force_destroy" {
  description = "Allow destroying the WAL-G bucket while it still contains backups. Leave false for anything you care about."
  type        = bool
  default     = false
}

variable "enable_cloud_logging" {
  description = "Ship every container's stdout/stderr to Cloud Logging with Docker's gcplogs log driver (the VM's service account gets roles/logging.logWriter). `docker logs` keeps working. Only applies to a new VM (user data is not re-applied to a running one)."
  type        = bool
  default     = true
}

variable "swap_size_gb" {
  description = "Swap file size on the boot disk. 0 = none."
  type        = number
  default     = 2
}

variable "swappiness" {
  description = "vm.swappiness when a swap file is created."
  type        = number
  default     = 10
}

variable "labels" {
  description = "Labels added to every resource that supports them."
  type        = map(string)
  default     = {}
}
