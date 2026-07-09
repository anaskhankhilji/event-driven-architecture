USE WAREHOUSE lambda_pipeline_wh;
USE DATABASE lambda_pipeline_db;
USE SCHEMA pipeline_schema;

CREATE OR REPLACE TABLE raw_users (
  raw_data VARIANT,
  file_name STRING,
  loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE PIPE raw_pipe
  AUTO_INGEST = TRUE
  AS
  COPY INTO raw_users (raw_data, file_name)
  FROM (
    SELECT $1, METADATA$FILENAME
    FROM @raw_stage
  )
  FILE_FORMAT = (TYPE = 'JSON');

SHOW PIPES;

SELECT SYSTEM$PIPE_STATUS('raw_pipe');

ALTER PIPE raw_pipe REFRESH;


SELECT * FROM raw_users;

CREATE OR REPLACE TABLE stage_users (
  user_id INT,
  name STRING,
  username STRING,
  email STRING,
  phone STRING,
  website STRING,
  city STRING,
  street STRING,
  zipcode STRING,
  company_name STRING,
  loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

INSERT INTO stage_users (user_id, name, username, email, phone, website, city, street, zipcode, company_name)
SELECT
  f.value:id::INT,
  f.value:name::STRING,
  f.value:username::STRING,
  f.value:email::STRING,
  f.value:phone::STRING,
  f.value:website::STRING,
  f.value:address.city::STRING,
  f.value:address.street::STRING,
  f.value:address.zipcode::STRING,
  f.value:company.name::STRING
FROM raw_users,
LATERAL FLATTEN(input => raw_data) f;

SELECT * FROM stage_users;

CREATE OR REPLACE TABLE final_users (
  user_id INT,
  name STRING,
  username STRING,
  email STRING,
  phone STRING,
  website STRING,
  city STRING,
  street STRING,
  zipcode STRING,
  company_name STRING,
  updated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);