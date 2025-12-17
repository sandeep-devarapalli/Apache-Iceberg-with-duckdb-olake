FROM debian:bookworm-slim

# Utilities needed by scripts (python for watermark state updates, curl for debugging)
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl python3 && \
    rm -rf /var/lib/apt/lists/*

# Copy DuckDB CLI from the official minimal image
COPY --from=duckdb/duckdb:latest /duckdb /usr/local/bin/duckdb

WORKDIR /workspace

CMD ["sh", "-lc", "sleep infinity"]


