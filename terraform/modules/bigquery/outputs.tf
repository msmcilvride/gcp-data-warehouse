output "dataset_ids" {
  description = "Map of dbt layer name to BigQuery dataset ID."
  value = {
    for k, v in google_bigquery_dataset.layers : k => v.dataset_id
  }
}
