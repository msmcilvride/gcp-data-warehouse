variable "project_id" {
  description = "GCP project ID in which to create Pub/Sub resources."
  type        = string
}

variable "topic_name" {
  description = "Name of the Pub/Sub topic to create."
  type        = string
}

variable "bigquery_table" {
  description = "BigQuery table to stream messages into (format: PROJECT_ID:DATASET.TABLE)."
  type        = string
}

variable "labels" {
  description = "Labels to apply to all Pub/Sub resources."
  type        = map(string)
  default     = {}
}
