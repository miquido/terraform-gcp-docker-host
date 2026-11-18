output "public_ip" {
  description = "Static public IP of the VM; the A records for <domain> and *.<domain> point to it."
  value       = google_compute_address.main.address
}

output "domain" {
  description = "Base domain"
  value       = var.domain
}

output "instance_id" {
  description = "ID of the VM instance"
  value       = google_compute_instance.main.id
}

output "instance_name" {
  description = "Name of the VM instance"
  value       = google_compute_instance.main.name
}

output "data_volume_id" {
  description = "ID of the persistent data disk"
  value       = google_compute_disk.data.id
}

output "service_account_email" {
  description = "Service account of the VM (grant it further roles here)"
  value       = google_service_account.main.email
}

output "walg_bucket" {
  description = "Bucket holding the WAL-G backups"
  value       = google_storage_bucket.walg.name
}

output "registry_url" {
  description = "Hostname of the built-in registry (empty when enable_registry is false)"
  value       = var.enable_registry ? "registry.${var.domain}" : ""
}

output "registry_username" {
  description = "User of the built-in registry"
  value       = var.enable_registry ? local.registry_username : ""
}

output "registry_password" {
  description = "Password of the built-in registry (generated unless registry_password was given)"
  value       = local.registry_password
  sensitive   = true
}

output "snapshot_policy_id" {
  description = "ID of the data disk snapshot schedule (null when enable_disk_snapshots is false)"
  value       = one(google_compute_resource_policy.snapshots[*].id)
}
