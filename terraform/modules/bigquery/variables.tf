variable "project_id" {
  description = "GCP project ID in which to create BigQuery resources."
  type        = string
}

variable "region" {
  description = "BigQuery dataset location (multi-region or single region)."
  type        = string
}

variable "labels" {
  description = "Labels to apply to all BigQuery resources."
  type        = map(string)
  default     = {}
}
