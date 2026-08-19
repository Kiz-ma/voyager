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

variable "billing_account_id" {
  description = "The billing account ID to attach budgets to"
  type        = string
  default     = "018057-C76444-B94FF1"
}
