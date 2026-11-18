resource "google_compute_network" "main" {
  name                    = "${var.project}-${var.environment}"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "main" {
  name          = "${var.project}-${var.environment}"
  region        = var.region
  network       = google_compute_network.main.id
  ip_cidr_range = "10.30.0.0/24"
}
