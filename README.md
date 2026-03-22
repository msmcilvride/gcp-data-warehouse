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

**Demo dataset:** [NYC TLC Yellow Taxi Trips](https://console.cloud.google.com/marketplace/product/city-of-new-york/nyc-tlc-trips) (BigQuery public dataset)

---

## Repository Structure

```
gcp-data-warehouse/
└── terraform/
    ├── main.tf                     # Root module — wires project + bigquery modules
    ├── variables.tf                # Input variable declarations
    ├── outputs.tf                  # Project ID, dataset IDs, console URL
    ├── locals.tf                   # Shared label map
    ├── versions.tf                 # Provider version pins
    ├── terraform.tfvars.example    # Template for local configuration
    └── modules/
        ├── project/                # GCP project creation + API enablement
        └── bigquery/               # BigQuery datasets + table schemas
            └── schemas/            # JSON schema files for each table
```

---

## Prerequisites

### 1. Install tools

```bash
brew install terraform google-cloud-sdk
terraform -version   # must be >= 1.6.0
gcloud --version
```

### 2. Authenticate with GCP

```bash
gcloud auth login
gcloud auth application-default login
```

The second command creates Application Default Credentials (ADC) at
`~/.config/gcloud/application_default_credentials.json`. The Terraform Google
provider uses ADC automatically — no credentials file path needed.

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

## Usage

```bash
# 1. Configure variables
cd terraform/
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — fill in billing_account_id and project_id at minimum

# 2. Initialize Terraform (downloads the Google provider)
terraform init

# 3. Preview the changes
terraform plan

# 4. Apply
terraform apply

# 5. Open BigQuery in the console
terraform output bigquery_console_url
```

### Verify

After a successful apply:

- Three BigQuery datasets are visible in the console: `bronze`, `silver`, `gold`
- Each dataset contains a stub table with a typed schema
- `terraform plan` shows no changes (idempotency)
- `terraform validate` and `terraform fmt -check ./...` pass

---

## Roadmap

- [x] **Step 1** — Terraform: BigQuery warehouse datasets (land/staging/intermediate/marts)
- [ ] **Step 2** — Ingestion: load NYC TLC public dataset into bronze
- [ ] **Step 3** — Transformation: dbt models for silver and gold layers
- [ ] **Step 4** — Orchestration: scheduled pipeline with Cloud Workflows or Composer
- [ ] **Step 5** — Observability: data quality checks and monitoring
