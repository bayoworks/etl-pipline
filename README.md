# ETL Assignment: Creating ETLs using AWS and Terraform

## Prerequisites
- AWS CLI configured with credentials that have permission to create S3, IAM, and Glue resources.
- Terraform installed (>= 1.2.0).
- Python locally only to edit files (no need to run ETL locally).
- The dataset file present at `dataset/iris.csv`.

## Steps

1. Clone this repo and cd into folder containing `terraform/`.

2. Edit variables if needed:
   - `terraform/variables.tf` for region, dataset path, bucket name, etc.

3. Initialize terraform:
```bash
cd terraform
terraform init

terraform plan (optional)

terraform apply
