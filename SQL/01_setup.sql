CREATE WAREHOUSE IF NOT EXISTS lambda_pipeline_wh
  WITH WAREHOUSE_SIZE = 'X-SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE;

CREATE DATABASE IF NOT EXISTS lambda_pipeline_db;

CREATE SCHEMA IF NOT EXISTS lambda_pipeline_db.pipeline_schema;

USE WAREHOUSE lambda_pipeline_wh;
USE DATABASE lambda_pipeline_db;
USE SCHEMA pipeline_schema;


ALTER STORAGE INTEGRATION s3_int
  SET STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::083141433583:role/snowflake_s3_role',
      STORAGE_ALLOWED_LOCATIONS = (
        's3://nifi-pipeline-data-as/products/',
        's3://lambda-pipeline-as/raw/'
      );

DESC STORAGE INTEGRATION s3_int;


