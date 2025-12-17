-- Attach Iceberg REST catalog (PostgreSQL-backed) option.
-- Requires: docker-compose.yml + docker-compose.catalog-rest.yml

ATTACH 'warehouse' AS iceberg_demo (
  TYPE ICEBERG,
  ENDPOINT 'http://rest-catalog:8181',
  AUTHORIZATION_TYPE 'none'
);

