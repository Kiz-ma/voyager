# Enable required APIs
locals {
  services = [
    "compute.googleapis.com",
    "container.googleapis.com",
    "sqladmin.googleapis.com",
    "secretmanager.googleapis.com",
    "dns.googleapis.com",
    "servicenetworking.googleapis.com"
  ]
}

resource "google_project_service" "services" {
  for_each           = toset(local.services)
  service            = each.key
  disable_on_destroy = false
}

# VPC
resource "google_compute_network" "vpc" {
  name                    = "voyager-vpc-test"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.services]
}

# Subnet
resource "google_compute_subnetwork" "subnet" {
  name          = "voyager-subnet-test"
  ip_cidr_range = "10.0.0.0/16"
  region        = var.region
  network       = google_compute_network.vpc.id
  private_ip_google_access = true
}

# Firewall Rule for Internal Communication
resource "google_compute_firewall" "internal" {
  name    = "voyager-allow-internal-test"
  network = google_compute_network.vpc.name

  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }
  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.0.0/8"]
}

# Cloud Router
resource "google_compute_router" "router" {
  name    = "voyager-router-test"
  region  = var.region
  network = google_compute_network.vpc.id
}

# Cloud NAT
resource "google_compute_router_nat" "nat" {
  name                               = "voyager-nat-test"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

# Secret Manager for Database Password
resource "google_secret_manager_secret" "db_password" {
  secret_id = "postgres-password"
  replication {
    auto {}
  }
  depends_on = [google_project_service.services]
}

resource "google_secret_manager_secret_version" "db_password_version" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = var.db_password
}

# Private Services Access (Required for Cloud SQL Private IP)
resource "google_compute_global_address" "private_ip_alloc" {
  name          = "private-ip-alloc"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.vpc.id
  depends_on    = [google_project_service.services]
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.vpc.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_alloc.name]
  depends_on              = [google_project_service.services]
}

# Cloud SQL (PostgreSQL)
resource "google_sql_database_instance" "postgres" {
  name             = "voyager-db-test"
  database_version = "POSTGRES_15"
  region           = var.region
  depends_on       = [google_service_networking_connection.private_vpc_connection]

  settings {
    tier = "db-f1-micro"
    
    # Private IP configuration
    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.vpc.id
    }
  }
  
  deletion_protection = false # Set to false to allow easy destroy for the assignment
}

resource "google_sql_user" "users" {
  name     = "voyager"
  instance = google_sql_database_instance.postgres.name
  password = var.db_password
}

# GKE Cluster
resource "google_container_cluster" "primary" {
  name     = "voyager-gke-test"
  location = var.zone
  network  = google_compute_network.vpc.name
  subnetwork = google_compute_subnetwork.subnet.name

  remove_default_node_pool = true
  initial_node_count       = 1

  # Private cluster configuration
  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  deletion_protection = false
}

# Main Node Pool
resource "google_container_node_pool" "main_nodes" {
  name       = "main-pool"
  location   = var.zone
  cluster    = google_container_cluster.primary.name
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    
    labels = {
      "pool" = "main"
    }

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}

# Tools Node Pool
resource "google_container_node_pool" "tools_nodes" {
  name       = "tools-pool"
  location   = var.zone
  cluster    = google_container_cluster.primary.name
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    
    labels = {
      "pool" = "tools"
    }
    
    taint {
      key    = "pool"
      value  = "tools"
      effect = "NO_SCHEDULE"
    }

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}

# Monitoring Node Pool
resource "google_container_node_pool" "monitoring_nodes" {
  name       = "monitoring-pool"
  location   = var.zone
  cluster    = google_container_cluster.primary.name
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    
    labels = {
      "pool" = "monitoring"
    }
    
    taint {
      key    = "pool"
      value  = "monitoring"
      effect = "NO_SCHEDULE"
    }

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}

# Public DNS Zone
resource "google_dns_managed_zone" "public_zone" {
  name        = "test-public-zone"
  dns_name    = "test-public.kizma.eu."
  description = "Public DNS zone for test environment"
  depends_on  = [google_project_service.services]
}

# Private DNS Zone
resource "google_dns_managed_zone" "private_zone" {
  name        = "test-private-zone"
  dns_name    = "test-private.kizma.eu."
  description = "Private DNS zone for test environment"
  visibility  = "private"
  private_visibility_config {
    networks {
      network_url = google_compute_network.vpc.id
    }
  }
  depends_on  = [google_project_service.services]
}

# DNS A Records
resource "google_dns_record_set" "frontend_record" {
  name         = google_dns_managed_zone.public_zone.dns_name
  managed_zone = google_dns_managed_zone.public_zone.name
  type         = "A"
  ttl          = 300
  rrdatas      = ["34.88.13.56"]
}

resource "google_dns_record_set" "backend_record" {
  name         = "api.${google_dns_managed_zone.public_zone.dns_name}"
  managed_zone = google_dns_managed_zone.public_zone.name
  type         = "A"
  ttl          = 300
  rrdatas      = ["34.88.13.56"]
}



