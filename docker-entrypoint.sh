#!/bin/bash

# CoEmu Server Startup Script
# This script handles database initialization and server startup

set -e

DB_PATH="/app/data/coemu.db"
MIGRATIONS_DIR="/app/migrations"

# Function to log messages
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Function to wait for database file to be accessible
wait_for_db() {
    local retries=10
    local count=0
    
    while [ $count -lt $retries ]; do
        if [ -f "$DB_PATH" ] || touch "$DB_PATH" 2>/dev/null; then
            log "Database file is accessible"
            return 0
        fi
        
        count=$((count + 1))
        log "Waiting for database file to be accessible... (attempt $count/$retries)"
        sleep 2
    done
    
    log "ERROR: Could not access database file after $retries attempts"
    return 1
}

# Function to run database migrations
run_migrations() {
    log "Running database migrations..."
    
    if [ ! -d "$MIGRATIONS_DIR" ]; then
        log "WARNING: Migrations directory not found at $MIGRATIONS_DIR"
        return 0
    fi
    
    if command -v sqlx >/dev/null 2>&1; then
        sqlx migrate run --database-url "sqlite://${DB_PATH}?mode=rwc"
        log "Database migrations completed successfully"
    else
        log "WARNING: sqlx command not found, skipping migrations"
    fi
}

# Function to start auth server
start_auth_server() {
    log "Starting CoEmu Auth Server..."
    log "Auth server will listen on port ${AUTH_PORT:-9958}"
    exec ./auth-server
}

# Function to start game server
start_game_server() {
    log "Starting CoEmu Game Server..."
    exec ./game-server
}

# Main execution
case "${1:-auth}" in
    "auth")
        log "Starting in AUTH SERVER mode"
        wait_for_db
        run_migrations
        start_auth_server
        ;;
    "game")
        log "Starting in GAME SERVER mode"
        wait_for_db
        # Give auth server time to complete migrations
        sleep 5
        start_game_server
        ;;
    "migrate")
        log "Running database migrations only"
        wait_for_db
        run_migrations
        ;;
    *)
        log "Usage: $0 [auth|game|migrate]"
        log "  auth    - Start the authentication server (default)"
        log "  game    - Start the game server"  
        log "  migrate - Run database migrations only"
        exit 1
        ;;
esac
