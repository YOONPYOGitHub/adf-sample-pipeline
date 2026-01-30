# Azure Data Factory Sample Pipeline

[![한국어](https://img.shields.io/badge/Language-한국어-blue)](README.ko.md) [![English](https://img.shields.io/badge/Language-English-red)](README.md)

A sample project demonstrating Azure Data Factory's Git integration, parameterized datasets, activity dependencies, and monitoring capabilities.

## Key Objectives

- **Version Control**: Code review, history tracking, and collaboration through ADF Git integration
- **Reusability**: Eliminate duplication with parameterized datasets
- **Automated Notifications**: Teams alerts based on success/failure
- **Monitoring**: Pipeline management through portal dashboards

---

## 1. ADF Git Integration (Version Control)

ADF integrates with Azure DevOps or GitHub to version control all resources as JSON files.

### Git Repository Configuration

Enable Git integration in ADF Studio under **Manage → Git configuration**.

![ADF Git Repository Settings](img/adf_gitrepository.png)

| Setting | Description |
|---------|-------------|
| Repository type | Azure DevOps Git or GitHub |
| Repository name | Git repository to connect |
| Collaboration branch | Collaboration branch (e.g., main) |
| Publish branch | Deployment branch (adf_publish) |
| Root folder | ADF resource storage path |

### Folder Structure

```
├── dataset/              # Dataset definitions
├── factory/              # Factory settings
├── integrationRuntime/   # Integration Runtime settings
├── linkedService/        # Linked services (Blob, PostgreSQL, etc.)
├── pipeline/             # Pipeline definitions
├── trigger/              # Schedule triggers
├── sample/               # Sample data and scripts
└── img/                  # Documentation images
```

### Benefits

- ✅ Quality control through code review
- ✅ Change history tracking and rollback
- ✅ Development/production separation using branch strategies
- ✅ Easy team collaboration

---

## 2. Parameterized Datasets (Reusability)

**Key Concept**: Instead of creating datasets for each CSV/table, use **parameters for dynamic processing**

### 2-1. Blob Dataset (`blob_csv`)

Handle multiple containers and files with a single dataset.

| Parameter | Description |
|-----------|-------------|
| `p_container` | Blob container name |
| `p_filename` | File name (wildcard supported: `*.csv`) |

![Blob Dataset Parameters](img/datasets_blob_parameter.png)

### 2-2. PostgreSQL Dataset (`pg_table_generic`)

Handle multiple schemas and tables with a single dataset.

| Parameter | Description |
|-----------|-------------|
| `p_schema` | PostgreSQL schema |
| `p_table` | Table name |

![PostgreSQL Dataset Parameters](img/datasets_postgresql_parameter.png)

### 2-3. ForEach + Copy Data Combination

Define multiple source→target mappings as a JSON array and process iteratively.

```json
[
  {"container":"customers", "filename":"*.csv", "schema":"public", "table":"stg_customers"},
  {"container":"orders", "filename":"*.csv", "schema":"public", "table":"stg_orders"},
  {"container":"orderitems", "filename":"*.csv", "schema":"public", "table":"stg_order_items"},
  {"container":"products", "filename":"*.csv", "schema":"public", "table":"stg_products"}
]
```

![ForEach Items Configuration](img/foreach_settings_items_json.png)

Use dynamic binding in Copy Data activity with `@item().container`, `@item().table`, etc.:

| Source Parameters | Sink Parameters |
|-------------------|-----------------|
| ![Source](img/copydata_source_parameter.png) | ![Sink](img/copydata_sink_parameter.png) |

### Result: Reduced Dataset Count

| Traditional Approach | Parameterized Approach |
|----------------------|------------------------|
| 4 CSVs → 4 Blob datasets | 1 parameterized dataset |
| 4 tables → 4 PG datasets | 1 parameterized dataset |
| **Total: 8 datasets** | **Total: 2 datasets** |

---

## 3. Activity Dependency Conditions

Four conditions to control pipeline flow:

| Condition | Description |
|-----------|-------------|
| ✅ **Succeeded** | Execute when previous activity succeeds |
| ❌ **Failed** | Execute when previous activity fails (error handling) |
| ✔️ **Completed** | Execute regardless of success/failure |
| ⏭️ **Skipped** | Execute when previous activity is skipped |

### Sample Pipeline Flow

![Pipeline Flow Overview](img/sample_pipeline.png)

```
ForEach (Copy Data: Blob → Staging)
         ↓ Succeeded
    ┌────┴────┐
    ↓         ↓
sql_dim_customers  sql_dim_products
    │         │
    └────┬────┘
         ↓ Succeeded
   sql_fact_orders
         ↓ Succeeded
sql_daily_sales_summary
       ↙     ↘
  Succeeded   Failed
      ↓         ↓
notify_success  notify_failure
  (Teams)        (Teams)
```

### Teams Notifications (WebActivity)

Branch based on success/failure to send notifications to Teams channels.

```json
{
  "text": "ADF Success | Pipeline=sample_pipeline | RunId=xxx | Time=2026-01-28T10:00:00Z"
}
```

Dynamic expression usage:
- `@pipeline().Pipeline` - Pipeline name
- `@pipeline().RunId` - Run ID
- `@utcNow()` - Current time

---

## 4. Portal Monitoring

### 4-1. Dashboard Monitoring

View the status of all pipelines, triggers, and Integration Runtimes at a glance.

![Dashboard Monitoring](img/adfportal_monitor_dashboards.png)

### 4-2. Pipeline Run Monitoring

View detailed logs of individual runs:
- Duration per activity
- Input/output data inspection
- Detailed error message review

![Pipeline Run Monitoring](img/adfportal_monitor_pipeline_run.png)

---

## 5. Sample Data and Scripts

Sample data and scripts are included for testing.

### Folder Structure

```
sample/
├── sample_databases/
│   ├── csv/                  # Sample CSV files
│   │   ├── customers.csv
│   │   ├── orders.csv
│   │   ├── order_items.csv
│   │   └── products.csv
│   ├── schema/               # Table creation scripts
│   │   ├── 01_staging.sql    # Staging tables
│   │   └── 02_warehouse.sql  # DW tables
│   └── sql/                  # Data transformation scripts
└── sample_pipeline_template/ # Pipeline template (ZIP)
```

### Table Structure

#### Staging Tables (Layer 1)
- `stg_customers` - Customer source data
- `stg_orders` - Order header data
- `stg_order_items` - Order detail data
- `stg_products` - Product source data

#### Data Warehouse Tables (Layer 2)
- `dw_dim_customers` - Customer dimension table
- `dw_dim_products` - Product dimension table
- `dw_fact_orders` - Order fact table
- `dw_daily_sales_summary` - Daily sales summary table

---

## 6. Quick Start

### 1️⃣ Create PostgreSQL Tables

```bash
# Create staging tables
psql -h <host> -U <user> -d <database> -f sample/sample_databases/schema/01_staging.sql

# Create DW tables
psql -h <host> -U <user> -d <database> -f sample/sample_databases/schema/02_warehouse.sql
```

### 2️⃣ Upload CSV Files to Blob Containers

Upload files from `sample/sample_databases/csv/` folder to each container:
- `customers.csv` → `customers` container
- `orders.csv` → `orders` container
- `order_items.csv` → `orderitems` container
- `products.csv` → `products` container

### 3️⃣ Configure Linked Services

- `blobadfdata` - Azure Blob Storage connection
- `postgresql002` - Azure PostgreSQL connection

### 4️⃣ Run the Pipeline

- **Manual execution**: Trigger `sample_pipeline` in ADF Studio
- **Scheduled execution**: Enable `Every 20min` trigger

---

## License

This project was created for internal training and testing purposes.
