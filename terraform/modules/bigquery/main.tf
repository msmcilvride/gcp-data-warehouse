locals {
  # dbt-aligned dataset layers. Names map directly to dbt's model folder
  # convention and custom_schema configuration in dbt_project.yml.
  datasets = {
    land = {
      description = "Raw ingestion layer. Data lands here unmodified from source systems. No dbt models write to this dataset — it is the input to staging."
    }
    staging = {
      description = "dbt staging layer (stg_ prefix). One-to-one with source tables. Light cleaning, renaming, and type casting only."
    }
    intermediate = {
      description = "dbt intermediate layer (int_ prefix). Business logic, joins, and transformations not yet ready for end-user consumption."
    }
    marts = {
      description = "dbt marts layer. Dimensional models and wide tables optimized for consumption by analysts and BI tools."
    }
  }
}

resource "google_bigquery_dataset" "layers" {
  for_each = local.datasets

  dataset_id  = each.key
  project     = var.project_id
  location    = var.region
  description = each.value.description

  labels = merge(var.labels, { layer = each.key })

  # Do not delete tables inside the dataset when Terraform destroys the dataset
  # resource. This prevents accidental data loss during refactors.
  delete_contents_on_destroy = false
}
