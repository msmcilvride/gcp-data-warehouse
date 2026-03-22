variable "billing_account_id" {
  description = "GCP billing account to attach to the new project (format: XXXXXX-XXXXXX-XXXXXX)."
  type        = string
}

variable "project_id" {
  description = "Globally unique GCP project ID (6–30 chars, lowercase letters, digits, hyphens)."
  type        = string
}

variable "project_name" {
  description = "Human-readable display name for the project. Defaults to project_id if empty."
  type        = string
  default     = ""
}

variable "org_id" {
  description = "GCP Organization ID. Mutually exclusive with folder_id. Leave blank for personal accounts."
  type        = string
  default     = ""
}

variable "folder_id" {
  description = "GCP Folder ID. Mutually exclusive with org_id. Leave blank for personal accounts."
  type        = string
  default     = ""
}

variable "region" {
  description = "BigQuery dataset location. Use multi-region (US, EU) or a single region (us-central1)."
  type        = string
  default     = "US"

  validation {
    condition = contains([
      "US", "EU",
      "us-central1", "us-east1", "us-east4", "us-west1", "us-west2",
      "europe-west1", "europe-west2", "europe-west3",
      "asia-east1", "asia-northeast1", "asia-southeast1",
    ], var.region)
    error_message = "region must be a valid BigQuery dataset location (e.g. US, EU, us-central1)."
  }
}

variable "environment" {
  description = "Environment label applied to all resources (e.g. dev, staging, prod)."
  type        = string
  default     = "dev"
}

variable "services" {
  description = "List of GCP APIs to enable on the project."
  type        = list(string)
  default = [
    "bigquery.googleapis.com",
    "bigquerystorage.googleapis.com",
    "storage.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "pubsub.googleapis.com",
  ]
}
