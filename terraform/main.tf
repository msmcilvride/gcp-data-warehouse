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

module "pubsub_cat_supplies" {
  source = "./modules/pubsub"

  project_id     = module.project.project_id
  topic_name     = "cat-supplies-telemetry"
  bigquery_table = "${module.project.project_id}:land.land_cat_supplies_telemetry"
  labels         = merge(local.common_labels, { pipeline = "cat-supplies" })

  depends_on = [module.bigquery, google_bigquery_table.land_cat_supplies_telemetry]
}

# Grant the Pub/Sub service agent permission to write to BigQuery.
# Required for BigQuery subscriptions.
resource "google_project_iam_member" "pubsub_bigquery_writer" {
  project = module.project.project_id
  role    = "roles/bigquery.dataEditor"
  member  = "serviceAccount:service-${module.project.project_number}@gcp-sa-pubsub.iam.gserviceaccount.com"

  depends_on = [module.project]
}

# Landing table for Cat Supplies telemetry events.
resource "google_bigquery_table" "land_cat_supplies_telemetry" {
  dataset_id          = module.bigquery.dataset_ids["land"]
  project             = module.project.project_id
  table_id            = "land_cat_supplies_telemetry"
  description         = "Raw Snowplow-style navigation events from the Cat Supplies merchant website. Written by the Pub/Sub BigQuery subscription."
  deletion_protection = false

  labels = merge(local.common_labels, { layer = "land", pipeline = "cat-supplies" })

  schema = jsonencode([
    { name = "event_id",           type = "STRING",    mode = "REQUIRED", description = "UUID uniquely identifying this event." },
    { name = "event_name",         type = "STRING",    mode = "REQUIRED", description = "Event type: page_view, product_view, add_to_cart, remove_from_cart, search, checkout_start, checkout_complete." },
    { name = "collector_tstamp",   type = "TIMESTAMP", mode = "REQUIRED", description = "UTC timestamp when the event was received by the collector." },
    { name = "dvce_created_tstamp",type = "TIMESTAMP", mode = "REQUIRED", description = "UTC timestamp when the event was created on the device." },
    { name = "user_id",            type = "STRING",    mode = "NULLABLE", description = "Authenticated user UUID. Null for anonymous sessions." },
    { name = "session_id",         type = "STRING",    mode = "REQUIRED", description = "Session UUID grouping events within a single browsing session." },
    { name = "page_url",           type = "STRING",    mode = "NULLABLE", description = "Full URL of the page on which the event fired." },
    { name = "page_title",         type = "STRING",    mode = "NULLABLE", description = "HTML title of the page." },
    { name = "product_id",         type = "STRING",    mode = "NULLABLE", description = "SKU or product identifier. Populated for product-related events." },
    { name = "product_name",       type = "STRING",    mode = "NULLABLE", description = "Display name of the product." },
    { name = "product_category",   type = "STRING",    mode = "NULLABLE", description = "Top-level product category (e.g. food, toys, grooming)." },
    { name = "product_price",      type = "FLOAT64",   mode = "NULLABLE", description = "Listed price of the product in USD at event time." },
    { name = "search_query",       type = "STRING",    mode = "NULLABLE", description = "Search term entered by the user. Populated for search events." },
    { name = "refr_url",           type = "STRING",    mode = "NULLABLE", description = "Referrer URL that led the user to this page." },
    { name = "br_name",            type = "STRING",    mode = "NULLABLE", description = "Browser name (e.g. Chrome, Firefox, Safari)." },
    { name = "os_name",            type = "STRING",    mode = "NULLABLE", description = "Operating system name (e.g. Windows, macOS, iOS)." },
    { name = "geo_country",        type = "STRING",    mode = "NULLABLE", description = "ISO 3166-1 alpha-2 country code derived from IP." }
  ])

  depends_on = [module.bigquery]
}
