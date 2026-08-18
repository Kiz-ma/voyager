# Google Cloud Storage bucket to store Terraform state for test and prod
resource "google_storage_bucket" "terraform_state" {
  name          = "${var.project_id}-terraform-state"
  location      = var.region
  force_destroy = true # Set to true to allow easy cleanup for the assignment

  uniform_bucket_level_access = true

  versioning {
    enabled = true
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
}

# Output the repository URL
output "repository_url" {
  value = "${google_artifact_registry_repository.voyager_repo.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.voyager_repo.repository_id}"
}
