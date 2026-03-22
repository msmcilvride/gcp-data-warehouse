# GCP Data Warehouse

A portfolio project demonstrating how to build and maintain a production-quality data warehouse on Google Cloud Platform.

The warehouse uses a **dbt-aligned layer architecture** implemented in BigQuery, with infrastructure managed by Terraform and transformations managed by dbt.

---

## Architecture

```
┌─────────┐     ┌─────────┐     ┌──────────────┐     ┌───────┐
│  Land   │────▶│ Staging │────▶│ Intermediate │────▶│ Marts │
│  (raw)  │     │ (stg_)  │     │   (int_)     │     │       │
└─────────┘     └─────────┘     └──────────────┘     └───────┘
 Ingestion        Light            Business             Serving
 only             cleaning         logic                tables
```

| BigQuery Dataset | dbt Folder | Purpose |
|-----------------|------------|---------|
| `land`          | *(none)*   | Raw ingestion — data arrives here unmodified, no dbt models write here |
| `staging`       | `models/staging/` | `stg_` models — one-to-one with sources, type casting and renaming only |
| `intermediate`  | `models/intermediate/` | `int_` models — joins and business logic, not exposed to end users |
| `marts`         | `models/marts/` | Dimensional models and wide tables for analysts and BI tools |

---

## Repository Structure

```
gcp-data-warehouse/
├── terraform/
│   ├── main.tf                     # Root module — wires all submodules
│   ├── variables.tf                # Input variable declarations
│   ├── outputs.tf                  # Project ID, dataset IDs, console URL
│   ├── locals.tf                   # Shared label map
│   ├── versions.tf                 # Provider version pins
│   ├── terraform.tfvars.example    # Template for local configuration
│   └── modules/
│       ├── project/                # GCP project creation + API enablement
│       ├── bigquery/               # BigQuery datasets + table schemas
│       └── pubsub/                 # Pub/Sub topic + pull subscription
└── pipelines/
    └── producer/
        └── cat_supplies_producer.py    # Publishes 1 simulated event/min
```

---

## Prerequisites

### 1. Install tools

```bash
brew install terraform google-cloud-sdk uv
terraform -version   # must be >= 1.6.0
gcloud --version
uv --version
```

### 2. Authenticate with GCP

```bash
gcloud auth login
gcloud auth application-default login
```

The second command creates Application Default Credentials (ADC) at
`~/.config/gcloud/application_default_credentials.json`. All Terraform and
Python GCP client library calls use ADC automatically.

**Important:** Set the ADC quota project to your warehouse project so the Python
GCP libraries bill against the correct account:

```bash
gcloud auth application-default set-quota-project YOUR_PROJECT_ID
```

### 3. Find your billing account

```bash
gcloud billing accounts list
# Note the ACCOUNT_ID column (format: XXXXXX-XXXXXX-XXXXXX)
```

### 4. (Optional) Find your org or folder

```bash
gcloud organizations list                                    # for org_id
gcloud resource-manager folders list --organization=ORG_ID   # for folder_id
```

For a personal GCP account with no organization, leave both `org_id` and
`folder_id` blank in your `terraform.tfvars`.

### 5. Bootstrap: enable the Resource Manager API

Terraform needs `cloudresourcemanager.googleapis.com` to create a new GCP
project — but this API must exist before Terraform can enable it. Enable it
once manually against any existing project in your account:

```bash
gcloud services enable cloudresourcemanager.googleapis.com \
  --project=ANY_EXISTING_PROJECT_ID
```

If you have no existing project, enable it via the
[GCP Console](https://console.cloud.google.com/apis/library/cloudresourcemanager.googleapis.com).

---

## Infrastructure Setup

```bash
# 1. Configure variables
cd terraform/
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — fill in billing_account_id and project_id at minimum

# 2. Initialize Terraform (downloads provider + modules)
terraform init

# 3. Preview the changes
terraform plan

# 4. Apply
terraform apply
```

This provisions:
- GCP project with BigQuery, Pub/Sub, and Storage APIs enabled
- Four BigQuery datasets: `land`, `staging`, `intermediate`, `marts`
- BigQuery table: `land.land_cat_supplies_telemetry`
- Pub/Sub topic `cat-supplies-telemetry` and BigQuery subscription
- IAM binding granting the Pub/Sub service agent write access to BigQuery

---

## Cat Supplies Streaming Pipeline

A simulated Snowplow-style event stream for a fictional Cat Supplies merchant
website. Navigation events (page views, product views, add-to-cart, searches,
checkouts) are published to Pub/Sub, which writes them directly into BigQuery
via a native BigQuery subscription — no pipeline code or workers required.

### Install Python dependencies

```bash
uv sync
```

### Run the producer

The producer publishes one randomised navigation event per minute.

```bash
# From the repo root
.venv/bin/python pipelines/producer/cat_supplies_producer.py \
  --project-id YOUR_PROJECT_ID

# Publish faster during development (e.g. every 5 seconds)
.venv/bin/python pipelines/producer/cat_supplies_producer.py \
  --project-id YOUR_PROJECT_ID \
  --interval 5
```

The producer runs until interrupted with `Ctrl-C`. Each published event is
logged to stdout:

```
Publishing to projects/YOUR_PROJECT_ID/topics/cat-supplies-telemetry every 60s. Ctrl-C to stop.
[2026-03-22T19:00:00+00:00] published product_view (event_id=3f2a1b8c…, msg_id=12345678)
```

Pub/Sub delivers each message to BigQuery automatically — the
`cat-supplies-telemetry-sub` subscription decodes the JSON against the table
schema and appends the row with no additional infrastructure.

### Verify data is landing

```bash
bq query --use_legacy_sql=false \
  'SELECT event_name, COUNT(*) AS cnt
   FROM `YOUR_PROJECT_ID.land.land_cat_supplies_telemetry`
   GROUP BY 1
   ORDER BY 2 DESC'
```

### Event schema

| Field | Type | Description |
|---|---|---|
| `event_id` | STRING | UUID uniquely identifying this event |
| `event_name` | STRING | `page_view`, `product_view`, `add_to_cart`, `remove_from_cart`, `search`, `checkout_start`, `checkout_complete` |
| `collector_tstamp` | TIMESTAMP | UTC timestamp when the event was received |
| `dvce_created_tstamp` | TIMESTAMP | UTC timestamp when the event was created on the device |
| `user_id` | STRING | Authenticated user UUID (null for anonymous sessions) |
| `session_id` | STRING | Session UUID grouping events within one browsing session |
| `page_url` | STRING | Full URL of the page |
| `page_title` | STRING | HTML title of the page |
| `product_id` | STRING | SKU — populated for product-related events |
| `product_name` | STRING | Display name of the product |
| `product_category` | STRING | Top-level category (`food`, `toys`, `grooming`, `litter`, `accessories`) |
| `product_price` | FLOAT64 | Listed price in USD at event time |
| `search_query` | STRING | Search term — populated for `search` events |
| `refr_url` | STRING | Referrer URL |
| `br_name` | STRING | Browser name |
| `os_name` | STRING | Operating system |
| `geo_country` | STRING | ISO 3166-1 alpha-2 country code |

---

## Roadmap

- [x] **Step 1** — Terraform: BigQuery warehouse datasets (land/staging/intermediate/marts)
- [x] **Step 2** — Streaming ingestion: Cat Supplies telemetry via Pub/Sub + Dataflow → `land`
- [ ] **Step 3** — Transformation: dbt models for staging/intermediate/marts
- [ ] **Step 4** — Orchestration: scheduled pipeline with Cloud Workflows or Composer
- [ ] **Step 5** — Observability: data quality checks and monitoring
