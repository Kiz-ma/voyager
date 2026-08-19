variable "project_id" {
  description = "The ID of the prod GCP project"
  type        = string
  default     = "voyager-prod-505721"
}

variable "region" {
  description = "The region to deploy resources in"
  type        = string
  default     = "europe-north1"
}

variable "zone" {
  description = "The primary zone to deploy resources in"
  type        = string
  default     = "europe-north1-a"
}

variable "db_password" {
  description = "The password for the Postgres database"
  type        = string
  sensitive   = true
  default     = "change_me_in_production_123"
}

variable "billing_account_id" {
  description = "The billing account ID to attach budgets to"
  type        = string
  default     = "018057-C76444-B94FF1"
}
