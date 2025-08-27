# Multi-stage build for pretix
FROM pretix/standalone:stable as base

# Switch to root to install additional packages
USER root

# Install additional dependencies if needed
RUN apt-get update && apt-get install -y \
    gettext \
    && rm -rf /var/lib/apt/lists/*

# Use existing pretixuser (UID 15371) for EFS permissions
RUN usermod -l pretix pretixuser && \
    groupmod -n pretix pretixuser

# Create necessary directories
RUN mkdir -p /data /etc/pretix && \
    chown -R 15371:15371 /data /etc/pretix

# Copy startup script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Switch back to pretix user
USER pretix

# Set working directory
WORKDIR /pretix/src

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8000/healthcheck/ || exit 1

# Use custom entrypoint
ENTRYPOINT ["/entrypoint.sh"]
CMD ["web"]
