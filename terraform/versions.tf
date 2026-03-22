terraform {
  required_version = ">= 1.6.0"

  # No backend block — state is stored locally by default.
  # This is intentional for a local development / demo setup.
  # To migrate to remote state (e.g. GCS), add a backend "gcs" block here.

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}
