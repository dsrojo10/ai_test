# Dockerfile for n8n
FROM n8nio/n8n:latest

# Set the user to root to install packages
USER root

# Install additional packages if needed
RUN apk add --no-cache \
    python3 \
    py3-pip \
    postgresql-client

# Switch back to node user
USER node

# Set working directory
WORKDIR /home/node

# Expose the port
EXPOSE 5678

