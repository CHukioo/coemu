# Multi-stage build for CoEmu (Conquer Online Server Emulator)
# Stage 1: Build environment
FROM rust:1.75-slim as builder

# Install necessary system dependencies
RUN apt-get update && apt-get install -y \
    pkg-config \
    libssl-dev \
    build-essential \
    sqlite3 \
    && rm -rf /var/lib/apt/lists/*

# Install Rust nightly toolchain and required components
RUN rustup default nightly && \
    rustup component add rustfmt clippy rust-src && \
    rustup target add wasm32-unknown-unknown

# Install sqlx-cli for database migrations
RUN cargo install sqlx-cli --no-default-features --features rustls,sqlite

# Set working directory
WORKDIR /app

# Copy manifests first for better layer caching
COPY Cargo.toml Cargo.lock rust-toolchain.toml rustfmt.toml ./
COPY crates/*/Cargo.toml ./crates/
COPY packets/*/Cargo.toml ./packets/
COPY server/*/Cargo.toml ./server/
COPY macros/*/Cargo.toml ./macros/
COPY tools/*/Cargo.toml ./tools/

# Create empty src directories to allow cargo fetch
RUN find . -name "Cargo.toml" -not -path "./Cargo.toml" -exec dirname {} \; | \
    xargs -I {} mkdir -p {}/src && \
    find . -name "Cargo.toml" -not -path "./Cargo.toml" -exec dirname {} \; | \
    xargs -I {} touch {}/src/lib.rs

# Pre-download dependencies
RUN cargo fetch

# Copy source code
COPY . .

# Build the servers
RUN cargo build --release --bin auth-server --bin game-server

# Stage 2: Runtime environment
FROM debian:bookworm-slim

# Install runtime dependencies
RUN apt-get update && apt-get install -y \
    sqlite3 \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create app user
RUN useradd -m -u 1000 coemu

# Set working directory
WORKDIR /app

# Copy built binaries
COPY --from=builder /app/target/release/auth-server /app/target/release/game-server /app/
COPY --from=builder /root/.cargo/bin/sqlx /usr/local/bin/

# Copy application files
COPY --chown=coemu:coemu data/ ./data/
COPY --chown=coemu:coemu migrations/ ./migrations/
COPY --chown=coemu:coemu .env.example ./.env
COPY --chown=coemu:coemu docker-entrypoint.sh ./

# Create data directory and set permissions
RUN mkdir -p /app/data && chown -R coemu:coemu /app && \
    chmod +x /app/docker-entrypoint.sh

# Switch to app user
USER coemu

# Expose ports (auth server on 9958, game server typically on different port)
EXPOSE 9958

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD pgrep -f "auth-server|game-server" > /dev/null || exit 1

# Default command (we'll override this in docker-compose)
CMD ["./docker-entrypoint.sh", "auth"]
