# Daily snapshots of the data disk (the Azure Backup / EBS lifecycle equivalent).
resource "google_compute_resource_policy" "snapshots" {
  count = var.enable_disk_snapshots ? 1 : 0

  name    = "${local.name}-snapshots"
  project = var.project_id
  region  = var.region

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = var.disk_snapshot_time
      }
    }

    retention_policy {
      max_retention_days    = var.disk_snapshot_retention_days
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }

    snapshot_properties {
      labels = local.labels
    }
  }
}

resource "google_compute_disk_resource_policy_attachment" "snapshots" {
  count = var.enable_disk_snapshots ? 1 : 0

  name    = google_compute_resource_policy.snapshots[0].name
  project = var.project_id
  disk    = google_compute_disk.data.name
  zone    = var.zone
}
