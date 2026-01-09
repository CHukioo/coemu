# CoEmu Coolify Deployment Configuration
# This file provides deployment instructions for Coolify

# Environment Variables (set these in Coolify's environment section):
# RUST_BACKTRACE=1
# LOG_VERBOSITY=2
# AUTH_PORT=9958
# DATA_LOCATION=/app/data

# Ports to expose:
# - Auth Server: 9958
# - Game Server: 5816 (adjust if your game server uses a different port)

# Persistent Storage:
# Mount a volume to /app/data to persist the SQLite database and game data

# Build Configuration:
# Use the provided Dockerfile in the repository root
# Build context should be the repository root

# Health Checks:
# The containers include built-in health checks
# Auth Server: Checks if auth-server process is running
# Game Server: Checks if game-server process is running

# Deployment Notes:
# 1. The auth server must start first and be healthy before the game server starts
# 2. Database migrations run automatically on auth server startup
# 3. Both servers share the same SQLite database file
# 4. Make sure to configure persistent storage for /app/data

# Resource Requirements (recommended):
# Memory: 512MB - 1GB per service
# CPU: 0.5 - 1 core per service
