module "docker_host" {
  source = "../.."

  project_id  = var.project_id
  project     = var.project
  environment = var.environment
  region      = var.region
  zone        = var.zone

  network    = google_compute_network.main.id
  subnetwork = google_compute_subnetwork.main.id

  domain        = var.domain
  dns_zone_name = var.dns_zone_name
  acme_email    = var.acme_email

  ssh_public_keys = var.ssh_public_keys
  ssh_ip_range    = var.ssh_ip_range

  oidc_jwks_url      = var.oidc_jwks_url
  oidc_audience      = var.oidc_audience
  oidc_expected_subs = var.oidc_expected_subs
  ip_allowlist       = var.ip_allowlist

  # throwaway example: let `tofu destroy` remove the backup bucket and skip the snapshot schedule
  walg_bucket_force_destroy = true
  enable_disk_snapshots     = false
}
