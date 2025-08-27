#!/bin/bash

# Wait for container to be ready
sleep 60

# Get the container ID
CONTAINER_ID=$(docker ps -q --filter "ancestor=*pretix*" | head -1)

if [ -z "$CONTAINER_ID" ]; then
    echo "No pretix container found, checking all containers..."
    docker ps -a
    exit 0
fi

echo "Found container: $CONTAINER_ID"
echo "Container logs:"
docker logs $CONTAINER_ID --tail 20

echo "Pretix post-deploy hook completed"
