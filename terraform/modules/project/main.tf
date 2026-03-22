resource "google_project" "this" {
  name            = var.project_name
  project_id      = var.project_id
  billing_account = var.billing_account_id

  # org_id and folder_id are mutually exclusive; use whichever is set.
  # For personal GCP accounts with no organization, leave both blank.
  org_id    = var.org_id != "" ? var.org_id : null
  folder_id = var.folder_id != "" ? var.folder_id : null

  labels = var.labels

  lifecycle {
    # Prevent accidental project deletion. GCP projects enter a 30-day grace
    # period on deletion, but all resources inside are immediately inaccessible.
    prevent_destroy = true
  }
}

resource "google_project_service" "apis" {
  for_each = toset(var.services)

  project = google_project.this.project_id
  service = each.value

  # Do not disable APIs when removing them from Terraform — disabling an API
  # on a live project is disruptive and potentially destructive.
  disable_on_destroy         = false
  disable_dependent_services = false
}
