# VPC
resource "google_compute_network" "vpc" {
  name                    = "voyager-vpc-prod"
  auto_create_subnetworks = false
}

# Subnet
resource "google_compute_subnetwork" "subnet" {
  name          = "voyager-subnet-prod"
  ip_cidr_range = "10.1.0.0/16"
  region        = var.region
  network       = google_compute_network.vpc.id
  private_ip_google_access = true
}

# Cloud Router
resource "google_compute_router" "router" {
  name    = "voyager-router-prod"
  region  = var.region
  network = google_compute_network.vpc.id
}

# Cloud NAT
resource "google_compute_router_nat" "nat" {
  name                               = "voyager-nat-prod"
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
}

resource "google_secret_manager_secret_version" "db_password_version" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = var.db_password
}

# Cloud SQL (PostgreSQL) - HA for Prod
resource "google_sql_database_instance" "postgres" {
  name             = "voyager-db-prod"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier = "db-f1-micro"
    availability_type = "REGIONAL" # High Availability
    
    backup_configuration {
      enabled                        = true
      point_in_time_recovery_enabled = true
    }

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

# GKE Cluster - Regional for HA Control Plane
resource "google_container_cluster" "primary" {
  name     = "voyager-gke-prod"
  location = var.region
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
  location   = var.region
  cluster    = google_container_cluster.primary.name
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}

# Tools Node Pool
resource "google_container_node_pool" "tools_nodes" {
  name       = "tools-pool"
  location   = var.region
  cluster    = google_container_cluster.primary.name
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}

# Monitoring Node Pool
resource "google_container_node_pool" "monitoring_nodes" {
  name       = "monitoring-pool"
  location   = var.region
  cluster    = google_container_cluster.primary.name
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}

# Public DNS Zone (Root Domain)
resource "google_dns_managed_zone" "public_zone" {
  name        = "prod-public-zone"
  dns_name    = "kizma.eu."
  description = "Public DNS zone for prod environment"
}

# Private DNS Zone
resource "google_dns_managed_zone" "private_zone" {
  name        = "prod-private-zone"
  dns_name    = "prod-private.kizma.eu."
  description = "Private DNS zone for prod environment"
  visibility  = "private"
  private_visibility_config {
    networks {
      network_url = google_compute_network.vpc.id
    }
  }
}
