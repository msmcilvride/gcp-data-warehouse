variable "project_id" {
  description = "Globally unique GCP project ID."
  type        = string
}

variable "project_name" {
  description = "Human-readable display name for the project."
  type        = string
}

variable "billing_account_id" {
  description = "GCP billing account to attach to the project."
  type        = string
}

variable "org_id" {
  description = "GCP Organization ID. Mutually exclusive with folder_id."
  type        = string
  default     = ""
}

variable "folder_id" {
  description = "GCP Folder ID. Mutually exclusive with org_id."
  type        = string
  default     = ""
}

variable "services" {
  description = "List of GCP APIs to enable on the project."
  type        = list(string)
}

variable "labels" {
  description = "Labels to apply to the project."
  type        = map(string)
  default     = {}
}
