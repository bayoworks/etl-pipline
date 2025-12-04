variable "aws_region" {
  type    = string
  default = "us-east-2"
}

variable "project_name" {
  type    = string
  default = "etl-assignment"
}

variable "bucket_name" {
  type    = string
  default = "bayo-terraform-glue-etl-bucket" # if empty Terraform will create a unique name
}

variable "dataset_local_path" {
  type    = string
  default = "../dataset/iris.csv" # adjust if different dataset
}

variable "dataset_object_key" {
  type    = string
  default = "raw/iris.csv"
}

variable "glue_script_local_path" {
  type    = string
  default = "../glue/glue_etl.py"
}

variable "glue_script_s3_key" {
  type    = string
  default = "scripts/glue_etl.py"
}

variable "glue_job_name" {
  type    = string
  default = "etl_assignment_glue_job"
}
