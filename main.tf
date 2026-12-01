locals {
  name = "${var.project}-${var.environment}-docker-host"

  labels = merge(var.labels, {
    project     = lower(var.project)
    environment = lower(var.environment)
  })

  dns_zone_project = coalesce(var.dns_zone_project, var.project_id)

  # Stable device name: GCE exposes attached disks under /dev/disk/by-id/google-<device_name>.
  data_disk_device_name = "data"
  data_disk_device      = "/dev/disk/by-id/google-${local.data_disk_device_name}"

  # Built-in registry: basic auth with generated credentials unless they are given. The host is
  # reachable from the internet, so the registry never runs without authentication here.
  registry_username = var.registry_username != "" ? var.registry_username : "ci"
  registry_password = var.enable_registry ? (var.registry_password != "" ? var.registry_password : random_password.registry[0].result) : ""
  registry_htpasswd = var.enable_registry ? (var.registry_htpasswd != "" ? var.registry_htpasswd : "${local.registry_username}:${bcrypt(local.registry_password)}") : ""

  # Swap file on the boot disk, created on first boot (idempotent).
  swap_runcmd = join(" && ", [
    "if [ ! -e /swapfile ]; then fallocate -l ${var.swap_size_gb}G /swapfile && chmod 600 /swapfile && mkswap /swapfile",
    "echo '/swapfile none swap sw 0 0' >> /etc/fstab; fi",
    "(swapon /swapfile || true)",
    "echo 'vm.swappiness=${var.swappiness}' > /etc/sysctl.d/99-swap.conf",
    "sysctl -q -p /etc/sysctl.d/99-swap.conf",
  ])

  # Docker log driver: ship every container's stdout to Cloud Logging. Written before Docker starts
  # (cloud-init write_files runs ahead of runcmd), so no daemon restart is needed. The project and the
  # instance are detected from the metadata server; the compose project/service labels become log labels.
  docker_daemon_json = jsonencode({
    "log-driver" = "gcplogs"
    "log-opts" = {
      "gcp-project"  = var.project_id
      "labels-regex" = "^com\\.docker\\.compose\\.(project|service)$"
    }
  })

  logging_write_files = var.enable_cloud_logging ? [
    {
      path    = "/etc/docker/daemon.json"
      content = local.docker_daemon_json
    },
  ] : []
}

module "docker_host" {
  source = "git::https://github.com/miquido/terraform-docker-host.git?ref=v2.5.0"

  vm_user      = var.admin_username
  block_device = local.data_disk_device

  domain                 = var.domain
  acme_email             = var.acme_email
  dns_challenge_provider = "gcloud"
  # Traefik (lego) authenticates against Cloud DNS with the VM's service account through the metadata
  # server: no key on the host. GCE_ZONE_ID skips the zone auto-detection (which needs project-wide list rights).
  dns_challenge_env = {
    GCE_PROJECT = local.dns_zone_project
    GCE_ZONE_ID = var.dns_zone_name
  }

  oidc_jwks_url               = var.oidc_jwks_url
  oidc_audience               = var.oidc_audience
  oidc_expected_subs          = var.oidc_expected_subs
  ip_allowlist                = var.ip_allowlist
  docker_compose_runner_image = var.docker_compose_runner_image
  enable_registry             = var.enable_registry
  registry_htpasswd           = local.registry_htpasswd
  registry_username           = local.registry_username
  registry_password           = local.registry_password
  docker_prune_schedule       = var.docker_prune_schedule
  enable_autoheal             = var.enable_autoheal
  ssh_public_keys             = var.ssh_public_keys

  # WAL-G to GCS. No credentials: WAL-G falls back to Application Default Credentials, i.e. the VM's
  # service account via the metadata server (also inside the pitr-restore helper containers).
  walg_env_vars = {
    WALG_GS_PREFIX          = "gs://${google_storage_bucket.walg.name}"
    WALG_COMPRESSION_METHOD = "lz4"
    PGHOST                  = "/var/run/postgresql"
  }

  extra_write_files = local.logging_write_files
  extra_runcmd      = var.swap_size_gb > 0 ? [local.swap_runcmd] : []
}

resource "random_password" "registry" {
  count   = var.enable_registry && var.registry_password == "" ? 1 : 0
  length  = 32
  special = false
}

###################################################
# Network
###################################################
resource "google_compute_address" "main" {
  name         = "${local.name}-ip"
  project      = var.project_id
  region       = var.region
  address_type = "EXTERNAL"
}

resource "google_compute_firewall" "ssh" {
  name          = "${local.name}-ssh"
  project       = var.project_id
  network       = var.network
  direction     = "INGRESS"
  source_ranges = [var.ssh_ip_range]
  target_tags   = [local.name]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "web" {
  name          = "${local.name}-web"
  project       = var.project_id
  network       = var.network
  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = [local.name]

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
}

resource "google_compute_firewall" "postgres" {
  count = length(var.postgres_ingress_cidr_blocks) > 0 ? 1 : 0

  name          = "${local.name}-postgres"
  project       = var.project_id
  network       = var.network
  direction     = "INGRESS"
  source_ranges = var.postgres_ingress_cidr_blocks
  target_tags   = [local.name]

  allow {
    protocol = "tcp"
    ports    = ["5432"]
  }
}

###################################################
# VM
###################################################
resource "google_service_account" "main" {
  project      = var.project_id
  account_id   = substr(replace(local.name, "/[^a-z0-9-]/", "-"), 0, 30)
  display_name = "Docker host ${local.name}"
}

resource "google_compute_instance" "main" {
  name         = local.name
  project      = var.project_id
  zone         = var.zone
  machine_type = var.machine_type
  tags         = [local.name]
  labels       = local.labels

  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image  = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size   = var.root_volume_size
      type   = "pd-balanced"
      labels = local.labels
    }
  }

  # The data disk is its own resource: it survives the VM (replace the VM and it is reattached).
  attached_disk {
    source      = google_compute_disk.data.self_link
    device_name = local.data_disk_device_name
    mode        = "READ_WRITE"
  }

  network_interface {
    subnetwork = var.subnetwork

    access_config {
      nat_ip = google_compute_address.main.address
    }
  }

  # Key-only login through metadata; OS Login is off so these keys are what counts.
  metadata = {
    ssh-keys       = join("\n", [for k in var.ssh_public_keys : "${var.admin_username}:${k}"])
    enable-oslogin = "FALSE"
    user-data      = module.docker_host.cloud_init_config
  }

  service_account {
    email  = google_service_account.main.email
    scopes = ["cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  lifecycle {
    # Cloud-init runs once; a new image or edited user data must not recreate the host (and its state).
    ignore_changes = [metadata["user-data"], boot_disk[0].initialize_params[0].image]
  }
}

resource "google_compute_disk" "data" {
  name     = "${local.name}-data"
  project  = var.project_id
  zone     = var.zone
  type     = var.data_volume_type
  size     = var.data_volume_size
  snapshot = var.data_volume_snapshot
  labels   = local.labels

  lifecycle {
    # Only used when the disk is (re)created, e.g. `tofu apply -replace` onto a snapshot; without this,
    # clearing the variable afterwards would replace the disk again.
    ignore_changes = [snapshot]
  }
}

###################################################
# WAL-G backups
###################################################
resource "random_string" "bucket_suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "google_storage_bucket" "walg" {
  # Bucket names are global; 3-63 chars, lowercase letters, digits, dashes.
  name                        = "${substr(replace(lower("${var.project}-${var.environment}"), "/[^a-z0-9-]/", ""), 0, 30)}-walg-${random_string.bucket_suffix.result}"
  project                     = var.project_id
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = var.walg_bucket_force_destroy
  labels                      = local.labels

  lifecycle_rule {
    condition {
      age = var.walg_backup_retention_days
    }
    action {
      type = "Delete"
    }
  }
}

# WAL-G reads, writes and deletes objects and reads bucket metadata.
resource "google_storage_bucket_iam_member" "walg_objects" {
  bucket = google_storage_bucket.walg.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.main.email}"
}

resource "google_storage_bucket_iam_member" "walg_meta" {
  bucket = google_storage_bucket.walg.name
  role   = "roles/storage.legacyBucketReader"
  member = "serviceAccount:${google_service_account.main.email}"
}

###################################################
# DNS
###################################################
data "google_dns_managed_zone" "main" {
  name    = var.dns_zone_name
  project = local.dns_zone_project
}

resource "google_dns_record_set" "apex" {
  count = var.create_apex_record ? 1 : 0

  project      = local.dns_zone_project
  managed_zone = data.google_dns_managed_zone.main.name
  name         = "${var.domain}."
  type         = "A"
  ttl          = 300
  rrdatas      = [google_compute_address.main.address]
}

resource "google_dns_record_set" "wildcard" {
  project      = local.dns_zone_project
  managed_zone = data.google_dns_managed_zone.main.name
  name         = "*.${var.domain}."
  type         = "A"
  ttl          = 300
  rrdatas      = [google_compute_address.main.address]
}

###################################################
# Identity permissions
###################################################
# Lets Traefik create and delete the _acme-challenge TXT records in the zone.
resource "google_dns_managed_zone_iam_member" "acme" {
  project      = local.dns_zone_project
  managed_zone = data.google_dns_managed_zone.main.name
  role         = "roles/dns.admin"
  member       = "serviceAccount:${google_service_account.main.email}"
}

# Lets the gcplogs driver write the container logs to Cloud Logging.
resource "google_project_iam_member" "logging" {
  count = var.enable_cloud_logging ? 1 : 0

  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.main.email}"
}
