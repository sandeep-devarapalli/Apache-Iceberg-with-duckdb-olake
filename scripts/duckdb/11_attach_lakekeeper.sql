-- Attach Lakekeeper catalog option.
-- Requires: docker-compose.yml + docker-compose.catalog-lakekeeper.yml

ATTACH 'warehouse' AS iceberg_demo (
  TYPE ICEBERG,
  ENDPOINT 'http://lakekeeper:8181/catalog/',
  AUTHORIZATION_TYPE 'none'
);

