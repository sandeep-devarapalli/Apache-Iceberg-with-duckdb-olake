-- MinIO S3 settings for DuckDB when running inside the docker-compose network.
-- MinIO API is reachable at http://minio:9000

SET s3_region='us-east-1';
-- Note: DuckDB expects the endpoint WITHOUT scheme (no http://).
SET s3_endpoint='minio:9000';
SET s3_access_key_id='admin';
SET s3_secret_access_key='password';
SET s3_url_style='path';
SET s3_use_ssl=false;

