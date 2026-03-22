resource "google_pubsub_topic" "this" {
  name    = var.topic_name
  project = var.project_id

  labels = var.labels
}

resource "google_pubsub_subscription" "this" {
  name    = "${var.topic_name}-sub"
  project = var.project_id
  topic   = google_pubsub_topic.this.name

  # Stream messages directly into BigQuery — no pipeline code required.
  bigquery_config {
    table               = var.bigquery_table
    use_table_schema    = true  # decode JSON using the BQ table schema
    drop_unknown_fields = true  # silently drop fields not in the schema
  }

  labels = var.labels
}
