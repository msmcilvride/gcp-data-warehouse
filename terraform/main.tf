provider "google" {
  # Authentication uses Application Default Credentials (ADC) automatically.
  # Run: gcloud auth application-default login
}

module "project" {
  source = "./modules/project"

  project_id         = var.project_id
  project_name       = coalesce(var.project_name, var.project_id)
  billing_account_id = var.billing_account_id
  org_id             = var.org_id
  folder_id          = var.folder_id
  services           = var.services
  labels             = local.common_labels
}

module "bigquery" {
  source = "./modules/bigquery"

  project_id = module.project.project_id
  region     = var.region
  labels     = local.common_labels

  # Ensure APIs are enabled before creating BigQuery resources.
  depends_on = [module.project]
}
