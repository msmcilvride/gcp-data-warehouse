output "project_id" {
  description = "The GCP project ID."
  value       = google_project.this.project_id
}

output "project_number" {
  description = "The numeric project number assigned by GCP."
  value       = google_project.this.number
}
