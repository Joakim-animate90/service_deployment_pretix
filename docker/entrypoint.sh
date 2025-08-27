#!/bin/bash

echo "Starting Pretix container..."
echo "DB_HOST: $DB_HOST"
echo "DB_PORT: $DB_PORT"
echo "DB_USER: $DB_USER"
echo "DB_NAME: $DB_NAME"
echo "REDIS_HOST: $REDIS_HOST"
echo "REDIS_PORT: $REDIS_PORT"

# Test basic commands
echo "Testing basic commands..."
if command -v getent >/dev/null 2>&1; then
    echo "getent found"
else
    echo "getent not found"
fi
if command -v timeout >/dev/null 2>&1; then
    echo "timeout found"
else
    echo "timeout not found"
fi
echo "Commands test complete"

# Simple wait for services using netcat/telnet
wait_for_service() {
    local host=$1
    local port=$2
    local service=$3
    echo "Waiting for $service at $host:$port..."
    
    # First try to resolve DNS
    if ! getent hosts "$host" > /dev/null 2>&1; then
        echo "DNS resolution failed for $host"
        return 1
    fi
    
    local max_attempts=12
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if timeout 10 bash -c "exec 3<>/dev/tcp/$host/$port && exec 3<&-" 2>/dev/null; then
            echo "$service is ready!"
            return 0
        fi
        echo "$service is not ready, waiting... (attempt $((attempt+1))/$max_attempts)"
        sleep 10
        attempt=$((attempt+1))
    done
    
    echo "Failed to connect to $service after $max_attempts attempts"
    return 1
}

wait_for_db() {
    echo "Testing database connectivity..."
    echo "DB_HOST: $DB_HOST"
    echo "DB_PORT: $DB_PORT"
    
    # Check if DB_HOST contains a port and split if necessary
    if [[ $DB_HOST == *":"* ]]; then
        DB_HOSTNAME=$(echo "$DB_HOST" | cut -d: -f1)
        DB_PORT_FROM_HOST=$(echo "$DB_HOST" | cut -d: -f2)
        # If DB_PORT is not already set, use the one from DB_HOST
        if [ -z "$DB_PORT" ]; then
            DB_PORT=$DB_PORT_FROM_HOST
        fi
    else
        DB_HOSTNAME=$DB_HOST
    fi

    # Use timeout to check if the host is resolvable
    if ! getent hosts "$DB_HOSTNAME" > /dev/null; then
        echo "DNS resolution failed for $DB_HOSTNAME"
        exit 1
    fi
    
    # Try basic TCP connection with shorter timeout
    if timeout 30 bash -c "exec 3<>/dev/tcp/$DB_HOSTNAME/$DB_PORT && exec 3<&-" 2>/dev/null; then
        echo "Database TCP connection successful"
    else
        echo "Database TCP connection failed, but continuing anyway..."
        echo "Pretix will handle database connection retries internally"
    fi
}

wait_for_redis() {
    echo "Testing Redis connectivity..."
    echo "REDIS_HOST: $REDIS_HOST" 
    echo "REDIS_PORT: $REDIS_PORT"
    
    # Similar approach for Redis - test DNS first
    if getent hosts "$REDIS_HOST" > /dev/null 2>&1; then
        echo "DNS resolution for Redis successful"
    else
        echo "DNS resolution failed for $REDIS_HOST"
        exit 1
    fi
    
    # Redis has SSL/TLS enabled, so skip basic TCP test
    echo "Redis has SSL/TLS encryption enabled"
    echo "Skipping basic TCP test - Pretix will handle SSL Redis connection"
    
    # Just verify the host is reachable
    if ping -c 1 -W 5 "$REDIS_HOST" > /dev/null 2>&1; then
        echo "Redis host is reachable via ping"
    else
        echo "WARNING: Redis host is not reachable via ping, but continuing..."
        echo "This might be normal if ICMP is blocked"
    fi
}

# Create pretix configuration
create_config() {
    echo "Creating pretix configuration..."
    
    # Use environment variables directly (set by Elastic Beanstalk)
    if [ -z "$PRETIX_SECRET_KEY" ]; then
        export PRETIX_SECRET_KEY="your-secret-key-here-change-in-production"
    fi
    
    # Create config file
    cat > /etc/pretix/pretix.cfg << EOF
[pretix]
instance_name=Pretix Production
url=https://antinvestor.tech
currency=USD
datadir=/data
trust_x_forwarded_for=on
trust_x_forwarded_proto=on
secret=${PRETIX_SECRET_KEY}

[database]
backend=postgresql
name=${DB_NAME}
user=${DB_USER}
password=${DB_PASSWORD}
host=${DB_HOST}
port=${DB_PORT}

[redis]
location=rediss://${REDIS_HOST}:${REDIS_PORT}/0?ssl_cert_reqs=none
sessions=true

[celery]
backend=rediss://${REDIS_HOST}:${REDIS_PORT}/1?ssl_cert_reqs=none
broker=rediss://${REDIS_HOST}:${REDIS_PORT}/2?ssl_cert_reqs=none
EOF

    chmod 600 /etc/pretix/pretix.cfg
}

# Start services based on command
case "$1" in
    web)
        echo "Starting pretix web server..."
        wait_for_db
        wait_for_redis
        create_config
        echo "Running migrations..."
        pretix migrate --noinput
        echo "Collecting static files..."
        pretix collectstatic --noinput
        echo "Starting web server on port 8000..."
        exec pretix runserver 0.0.0.0:8000
        ;;
    *)
        echo "Running command: $@"
        exec "$@"
        ;;
esac
