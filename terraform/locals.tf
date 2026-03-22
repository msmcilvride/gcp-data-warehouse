locals {
  common_labels = {
    project    = var.project_id
    environment = var.environment
    managed_by  = "terraform"
  }
}
