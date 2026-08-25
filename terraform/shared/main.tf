# Google Cloud Storage bucket to store Terraform state for test and prod
resource "google_storage_bucket" "terraform_state" {
  name          = "${var.project_id}-terraform-state"
  location      = var.region
  force_destroy = true # Set to true to allow easy cleanup for the assignment

  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age = 30
      num_newer_versions = 5
    }
    action {
      type = "Delete"
    }
  }
}

# Enable Artifact Registry API
resource "google_project_service" "artifactregistry" {
  service            = "artifactregistry.googleapis.com"
  disable_on_destroy = false
}

# Artifact Registry for Docker images
resource "google_artifact_registry_repository" "voyager_repo" {
  location      = var.region
  repository_id = "voyager-repo"
  description   = "Docker repository for Voyager sample application"
  format        = "DOCKER"
  depends_on    = [google_project_service.artifactregistry]

  cleanup_policies {
    id     = "delete-old-versions"
    action = "DELETE"
    condition {
      older_than = "2592000s" # 30 days
    }
  }
  
  cleanup_policies {
    id     = "keep-minimum-versions"
    action = "KEEP"
    condition {
      newer_than = "86400s" # 1 day
    }
  }
}

# Output the repository URL
output "repository_url" {
  value = "${google_artifact_registry_repository.voyager_repo.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.voyager_repo.repository_id}"
}

# Cloud Storage bucket for Logs
resource "google_storage_bucket" "logs_bucket" {
  name          = "${var.project_id}-logs"
  location      = var.region
  force_destroy = true

  uniform_bucket_level_access = true

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type = "Delete"
    }
  }
}

# Cloud Logging Sink to route logs to the bucket
resource "google_logging_project_sink" "shared_logs" {
  name                   = "shared-logs-to-gcs"
  destination            = "storage.googleapis.com/${google_storage_bucket.logs_bucket.name}"
  unique_writer_identity = true
}

# Grant the Log Sink writer identity permission to write to the bucket
resource "google_storage_bucket_iam_member" "log_writer" {
  bucket = google_storage_bucket.logs_bucket.name
  role   = "roles/storage.objectCreator"
  member = google_logging_project_sink.shared_logs.writer_identity
}

