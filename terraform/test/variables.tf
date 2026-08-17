variable "project_id" {
  description = "The ID of the test GCP project"
  type        = string
  default     = "voyager-test-505721"
}

variable "region" {
  description = "The region to deploy resources in"
  type        = string
  default     = "europe-north1"
}

variable "zone" {
  description = "The zone to deploy resources in"
  type        = string
  default     = "europe-north1-a"
}

variable "db_password" {
  description = "The password for the Postgres database"
  type        = string
  sensitive   = true
  default     = "change_me_in_production_123"
}
