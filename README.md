# Automated Cloud Audit & Cost-Governance Infrastructure (Terraform + GCP)

[![Terraform IaC CI](https://github.com/ParamitaDharChaudhury/gcp-log-archiver-terraform/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/ParamitaDharChaudhury/gcp-log-archiver-terraform/actions/workflows/terraform-ci.yml)

An Infrastructure-as-Code (IaC) solution built with **Terraform** to automate Google Cloud log routing, tiered storage cost optimization, BigQuery error analytics, and least-privilege IAM governance.

## Architecture

```mermaid
flowchart LR
    CL[Cloud Logging\nCloud Run Job Logs] -->|All Job Logs| SINK1[Logging Sink\ngcs-audit-archive-sink]
    CL -->|severity >= ERROR| SINK2[Logging Sink\nbq-error-analytics-sink]

    SINK1 -->|roles/storage.objectCreator| GCS[(Cloud Storage Bucket\nUniform Access + Enforced PAP)]
    GCS -->|30 Days| NEAR[Nearline Class]
    NEAR -->|90 Days| ARCH[Archive Class]

    SINK2 -->|roles/bigquery.dataEditor| BQ[(BigQuery Dataset\nPartitioned Tables + 30d TTL)]
```

## Google Cloud Services & ACE Domains Covered
- **Terraform IaC (`main.tf`):** Declaratively provisions storage, analytics, logging sinks, and IAM bindings with repeatable state management.
- **Cloud Storage Lifecycle & Security (Section 2, 3 & 4):** Enforces `uniform_bucket_level_access` and `public_access_prevention`, while automatically transitioning objects to **Nearline** (30 days) and **Archive** (90 days) to minimize long-term compliance costs.
- **BigQuery Partitioned Tables (Section 2 & 3):** Uses `use_partitioned_tables = true` and a 30-day table expiration (`default_table_expiration_ms`) for fast, cost-bounded SQL troubleshooting of `ERROR` logs.
- **Least-Privilege IAM Bindings (Section 4):** Assigns `unique_writer_identity` per sink and grants only `roles/storage.objectCreator` and `roles/bigquery.dataEditor` at the resource level rather than project-wide roles.

## Deployment Commands (Cloud Shell)
```bash
terraform init
terraform plan -var="project_id=YOUR_PROJECT_ID"
terraform apply -var="project_id=YOUR_PROJECT_ID"
```

## Related Portfolio Projects
- **[gcp-playwright-monitor](https://github.com/ParamitaDharChaudhury/gcp-playwright-monitor):** Serverless website health & price monitoring pipeline using Python, Playwright, Docker, Cloud Run Jobs, and Cloud Scheduler.

