import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from pyspark.context import SparkContext
from pyspark.sql.functions import col, when
from pyspark.sql import functions as F

# expected args are passed by Glue; keep minimal
args = getResolvedOptions(sys.argv, ['JOB_NAME', 'raw_s3_path', 'output_s3_prefix'])
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
logger = glueContext.get_logger()

# update these S3 paths (Glue job uses the same bucket we created)
RAW_S3_PATH = args['raw_s3_path']
OUTPUT_S3_PREFIX = args['output_s3_prefix']

def main():
    logger.info("Starting ETL job")
    try:
        # Read CSV into Spark DataFrame with header inference
        df = spark.read.option("header", "true").option("inferSchema", "true").csv(RAW_S3_PATH)

        logger.info(f"Read {df.count()} rows from {RAW_S3_PATH}")

        # Simple validation: drop rows with nulls in critical columns
        required_columns = ["sepal_length", "sepal_width", "petal_length", "petal_width", "species"]
        # normalize column names (makes sure lowercase, no spaces) - adjust if needed
        for c in df.columns:
            df = df.withColumnRenamed(c, c.strip().lower().replace(" ", "_"))

        # drop rows with nulls in required columns
        df_clean = df.dropna(subset=required_columns)

        logger.info(f"After dropping nulls: {df_clean.count()} rows")

        # Example transform: cast columns to double and create a derived column
        df_trans = df_clean \
            .withColumn("sepal_length", col("sepal_length").cast("double")) \
            .withColumn("sepal_width", col("sepal_width").cast("double")) \
            .withColumn("petal_length", col("petal_length").cast("double")) \
            .withColumn("petal_width", col("petal_width").cast("double")) \
            .withColumn("sepal_area", col("sepal_length") * col("sepal_width"))

        # Basic validation: ensure no negative lengths
        df_valid = df_trans.filter(
            (col("sepal_length") > 0) &
            (col("sepal_width") > 0) &
            (col("petal_length") > 0) &
            (col("petal_width") > 0)
        )

        num_invalid = df_trans.count() - df_valid.count()
        if num_invalid > 0:
            logger.warn(f"Found {num_invalid} invalid rows which will be dropped")

        # Write cleaned data as Parquet partitioned by species
        df_valid.write.mode("overwrite").partitionBy("species").parquet(OUTPUT_S3_PREFIX)

        logger.info("ETL job completed successfully")
    except Exception as e:
        logger.error("ETL job failed", exc_info=True)
        raise

if __name__ == "__main__":
    main()
