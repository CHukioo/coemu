# CoEmu Coolify Deployment Guide

This guide will help you deploy the CoEmu (Conquer Online Server Emulator) on Coolify.

## Prerequisites

- Coolify instance running
- Git repository access to this CoEmu project
- Basic understanding of Docker and game servers

## Deployment Steps

### 1. Create New Application in Coolify

1. Go to your Coolify dashboard
2. Create a new application
3. Select "Docker Compose" as the deployment type
4. Connect your Git repository (this CoEmu repo)

### 2. Configure Environment Variables

In Coolify's environment section, add these variables:

```bash
RUST_BACKTRACE=1
LOG_VERBOSITY=2
AUTH_PORT=9958
DATA_LOCATION=/app/data
DATABASE_URL=sqlite:///app/data/coemu.db?mode=rwc
```

### 3. Configure Ports

Expose these ports in Coolify:

- **9958** - Auth Server (required for client connections)
- **5816** - Game Server (adjust if your configuration uses different port)

### 4. Configure Persistent Storage

**Important**: Mount a persistent volume to `/app/data` to preserve:
- SQLite database (`coemu.db`)
- Game data files
- Configuration files

### 5. Deploy

1. Commit all Docker files to your repository
2. Deploy using Coolify's deployment interface
3. Monitor the deployment logs

## Architecture

The deployment consists of two main services:

### Auth Server (`coemu-auth`)
- Handles player authentication
- Runs database migrations on startup
- Listens on port 9958
- Must start first and be healthy before game server

### Game Server (`coemu-game`)
- Handles game world interactions
- Depends on auth server being healthy
- Listens on port 5816 (configurable)

## Post-Deployment Configuration

### 1. Create Player Accounts

After deployment, you need to create player accounts manually:

1. Access your server's database (SQLite file at `/app/data/coemu.db`)
2. Use the hash-pwd tool to generate password hashes:

```bash
# Access the container
docker exec -it coemu-auth-server ./hash-pwd your_password_here

# Example output:
# $2b$12$iSrnkacd/i/8eZr5pBoDlO5qcbLmLUWGQ6IN.oQuemnlRKU/NExIW
```

3. Insert into accounts table:
```sql
INSERT INTO accounts (username, password) 
VALUES ('your_username', '$2b$12$iSrnkacd/i/8eZr5pBoDlO5qcbLmLUWGQ6IN.oQuemnlRKU/NExIW');
```

### 2. Configure Game Client

Players need to configure their Conquer Online client:

1. Create shortcut to `Conquer.exe` with `blacknull` argument
2. Edit `server.dat`:

```ini
[Header]
GroupAmount=1
Group1=GroupPic4

[Group1]
ServerAmount=1

Server1=CoEmu
Ip1=YOUR_SERVER_IP
Port1=9958
ServerName1=CoEmu
HintWord1=
Pic1=servericon33
```

## Monitoring

### Health Checks

Both services include built-in health checks:
- Monitor service status in Coolify dashboard
- Check container logs for errors

### Logs

Monitor application logs through Coolify:
- Auth server logs show authentication attempts
- Game server logs show player connections and game events

### Resource Usage

Recommended resources per service:
- **Memory**: 512MB - 1GB
- **CPU**: 0.5 - 1 core

## Troubleshooting

### Common Issues

1. **Database Migration Errors**
   - Check if `/app/data` volume is properly mounted
   - Verify file permissions on the data directory

2. **Connection Issues**
   - Ensure port 9958 is properly exposed and accessible
   - Check if auth server is healthy before game server starts

3. **Build Failures**
   - Verify Rust nightly toolchain installation
   - Check for missing dependencies in Dockerfile

### Debugging Commands

```bash
# Check running services
docker ps

# View auth server logs
docker logs coemu-auth-server

# View game server logs  
docker logs coemu-game-server

# Access auth server container
docker exec -it coemu-auth-server bash

# Check database
docker exec -it coemu-auth-server sqlite3 /app/data/coemu.db ".tables"
```

## Security Considerations

1. **Database Security**
   - SQLite database contains sensitive player data
   - Ensure proper backup procedures
   - Consider encryption for production deployments

2. **Network Security** 
   - Only expose necessary ports (9958, 5816)
   - Consider using reverse proxy for additional security
   - Monitor for unusual connection patterns

3. **Access Control**
   - Limit direct container access
   - Use strong passwords for admin accounts
   - Regular security updates

## Backup and Recovery

### Backup
```bash
# Backup database
docker cp coemu-auth-server:/app/data/coemu.db ./backup-$(date +%Y%m%d).db

# Backup entire data volume
docker run --rm -v coemu_coemu-data:/data -v $(pwd):/backup alpine tar czf /backup/backup.tar.gz /data
```

### Recovery
```bash
# Restore database
docker cp backup-YYYYMMDD.db coemu-auth-server:/app/data/coemu.db

# Restart services
docker-compose restart
```

## Performance Tuning

1. **Database Optimization**
   - Regular VACUUM operations for SQLite
   - Monitor database file size growth

2. **Memory Management**
   - Adjust container memory limits based on player count
   - Monitor memory usage patterns

3. **Network Optimization**
   - Consider connection pooling for high player counts
   - Monitor network I/O patterns

For additional help, refer to the main README.md or create an issue in the project repository.
