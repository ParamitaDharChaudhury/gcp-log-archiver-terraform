terraform {
  required_version = ">= 1.5.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

variable "project_id" {
  description = "Google Cloud Project ID"
  type        = string
  default     = "example-gcp-audit-project"
}

variable "region" {
  description = "Default Google Cloud region"
  type        = string
  default     = "asia-south1"
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# 1. Cold Compliance Storage Bucket with Lifecycle Governance (ACE Section 3 & 4)
resource "google_storage_bucket" "audit_archive_bucket" {
  name                        = "${var.project_id}-audit-log-archive"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }
  }

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type          = "SetStorageClass"
      storage_class = "ARCHIVE"
    }
  }
}

# 2. Hot Analytics BigQuery Dataset with 30-Day Expiration (ACE Section 3)
resource "google_bigquery_dataset" "error_logs_dataset" {
  dataset_id                  = "cloud_run_error_logs"
  friendly_name               = "Cloud Run Error Logs"
  description                 = "Hot analytics dataset for recent application ERROR logs"
  location                    = var.region
  default_table_expiration_ms = 2592000000 # 30 days in milliseconds
}

# 3. Cloud Logging Sink -> Cloud Storage (Long-Term Archive)
resource "google_logging_project_sink" "gcs_archive_sink" {
  name                   = "gcs-audit-archive-sink"
  destination            = "https://googleapis.com{google_storage_bucket.audit_archive_bucket.name}"
  filter                 = "resource.type=\"cloud_run_job\""
  unique_writer_identity = true
}

# 4. Cloud Logging Sink -> BigQuery (Fast SQL Troubleshooting)
resource "google_logging_project_sink" "bq_error_sink" {
  name                   = "bq-error-analytics-sink"
  destination            = "https://googleapis.com{var.project_id}/datasets/${google_bigquery_dataset.error_logs_dataset.dataset_id}"
  filter                 = "resource.type=\"cloud_run_job\" AND severity>=ERROR"
  unique_writer_identity = true

  bigquery_options {
    use_partitioned_tables = true
  }
}

# 5. Least-Privilege IAM Bindings for Sink Writer Identities (ACE Section 4)
resource "google_storage_bucket_iam_member" "gcs_sink_writer" {
  bucket = google_storage_bucket.audit_archive_bucket.name
  role   = "roles/storage.objectCreator"
  member = google_logging_project_sink.gcs_archive_sink.writer_identity
}

resource "google_bigquery_dataset_iam_member" "bq_sink_writer" {
  dataset_id = google_bigquery_dataset.error_logs_dataset.dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = google_logging_project_sink.bq_error_sink.writer_identity
}
