output "project_id" {
  description = "The GCP project ID created by Terraform."
  value       = module.project.project_id
}

output "project_number" {
  description = "The numeric project number assigned by GCP."
  value       = module.project.project_number
}

output "bigquery_datasets" {
  description = "Map of medallion layer name to BigQuery dataset ID."
  value       = module.bigquery.dataset_ids
}

output "bigquery_console_url" {
  description = "Direct link to BigQuery in the GCP Console."
  value       = "https://console.cloud.google.com/bigquery?project=${module.project.project_id}"
}
