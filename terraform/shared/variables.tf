variable "project_id" {
  description = "The ID of the shared GCP project"
  type        = string
  default     = "voyager-shared-505721"
}

variable "region" {
  description = "The region to deploy resources in"
  type        = string
  default     = "europe-north1"
}
