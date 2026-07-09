USE WAREHOUSE lambda_pipeline_wh;
USE DATABASE lambda_pipeline_db;
USE SCHEMA pipeline_schema;

CREATE OR REPLACE STREAM raw_users_stream ON TABLE raw_users;

CREATE OR REPLACE STREAM stage_users_stream ON TABLE stage_users;

CREATE OR REPLACE TASK task_raw_to_stage
  WAREHOUSE = lambda_pipeline_wh
  SCHEDULE = '1 MINUTE'
WHEN
  SYSTEM$STREAM_HAS_DATA('raw_users_stream')
AS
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
FROM raw_users_stream,
LATERAL FLATTEN(input => raw_data) f;

CREATE OR REPLACE TASK task_stage_to_final
  WAREHOUSE = lambda_pipeline_wh
  AFTER task_raw_to_stage
AS
MERGE INTO final_users AS target
USING (
  SELECT user_id, name, username, email, phone, website, city, street, zipcode, company_name
  FROM stage_users_stream
) AS source
ON target.user_id = source.user_id
WHEN MATCHED THEN
  UPDATE SET
    name = source.name,
    username = source.username,
    email = source.email,
    phone = source.phone,
    website = source.website,
    city = source.city,
    street = source.street,
    zipcode = source.zipcode,
    company_name = source.company_name,
    updated_at = CURRENT_TIMESTAMP()
WHEN NOT MATCHED THEN
  INSERT (user_id, name, username, email, phone, website, city, street, zipcode, company_name, updated_at)
  VALUES (source.user_id, source.name, source.username, source.email, source.phone, source.website, source.city, source.street, source.zipcode, source.company_name, CURRENT_TIMESTAMP());

ALTER TASK task_stage_to_final RESUME;
ALTER TASK task_raw_to_stage RESUME;

SHOW TASKS;


SELECT NAME, STATE, SCHEDULED_TIME, COMPLETED_TIME, ERROR_MESSAGE
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
  SCHEDULED_TIME_RANGE_START => DATEADD(MINUTES, -15, CURRENT_TIMESTAMP())
))
ORDER BY SCHEDULED_TIME DESC;
SELECT CURRENT_TIMESTAMP();

INSERT INTO raw_users (raw_data, file_name)
SELECT PARSE_JSON('[
  {
    "id": 401,
    "name": "Fresh Test",
    "username": "fresh_test",
    "email": "fresh@example.com",
    "phone": "021-222-3333",
    "website": "fresh.com",
    "address": {"city": "Karachi", "street": "Fresh Street", "zipcode": "76000"},
    "company": {"name": "Fresh Co"}
  }
]'), 'fresh_stream_test.json';

SELECT SYSTEM$STREAM_HAS_DATA('raw_users_stream');
SELECT * FROM final_users WHERE user_id = 401;

SELECT * FROM raw_users ORDER BY loaded_at DESC LIMIT 20;
SELECT * FROM stage_users ORDER BY loaded_at DESC LIMIT 20;
SELECT * FROM final_users ORDER BY updated_at DESC LIMIT 20;

