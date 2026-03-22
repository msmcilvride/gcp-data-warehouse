output "topic_name" {
  description = "Fully-qualified Pub/Sub topic name (projects/{project}/topics/{name})."
  value       = google_pubsub_topic.this.id
}

output "subscription_name" {
  description = "Fully-qualified Pub/Sub subscription name."
  value       = google_pubsub_subscription.this.id
}
