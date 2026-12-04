terraform {
  required_version = ">= 1.5.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

variable "project_id" {
  description = "Project that owns the pool and volume"
  type        = string
}

variable "region" {
  description = "Region for the pool and volume"
  type        = string
  default     = "us-central1"
}

resource "google_project_service" "apis" {
  for_each = toset(["netapp.googleapis.com", "servicenetworking.googleapis.com", "compute.googleapis.com"])

  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}

resource "google_compute_network" "example" {
  name                    = "netapp-example"
  auto_create_subnetworks = false

  depends_on = [google_project_service.apis]
}

# NetApp Volumes reaches your VPC through private services access
resource "google_compute_global_address" "netapp" {
  name          = "netapp-example-psa"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 24
  network       = google_compute_network.example.id
}

resource "google_service_networking_connection" "netapp" {
  network                 = google_compute_network.example.id
  service                 = "netapp.servicenetworking.goog"
  reserved_peering_ranges = [google_compute_global_address.netapp.name]
}

resource "google_compute_network_peering_routes_config" "netapp" {
  peering = google_service_networking_connection.netapp.peering
  network = google_compute_network.example.name

  import_custom_routes = true
  export_custom_routes = true
}

module "netapp_volumes" {
  source = "../.."

  project_id = var.project_id
  location   = var.region
  network    = google_compute_network.example.id

  pools = {
    premium = {
      service_level = "PREMIUM"
      capacity_gib  = 2048
    }
  }

  volumes = {
    data01 = {
      pool_key     = "premium"
      capacity_gib = 1024
      protocols    = ["NFSV3"]

      export_policy_rules = [
        {
          allowed_clients = "10.0.0.0/8"
          access_type     = "READ_WRITE"
        }
      ]

      snapshot_policy = {
        daily = {
          snapshots_to_keep = 7
          hour              = 2
        }
      }
    }
  }

  labels = {
    environment = "example"
    managed-by  = "terraform"
  }

  depends_on = [
    google_service_networking_connection.netapp,
    google_compute_network_peering_routes_config.netapp,
  ]
}

output "volume_mount_paths" {
  value = module.netapp_volumes.volume_mount_paths
}
