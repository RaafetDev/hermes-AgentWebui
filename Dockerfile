FROM python:3.12-slim

# System dependencies for git, audio/media tools, and building Python packages
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    build-essential \
    ffmpeg \
    libatomic1 \
    && rm -rf /var/lib/apt/lists/*

# Create application directories
WORKDIR /app

# Create a single shared virtual environment
RUN python -m venv /app/venv
ENV PATH="/app/venv/bin:$PATH"
RUN pip install --no-cache-dir --upgrade pip setuptools wheel

# 1. Clone and install NousResearch Hermes Agent in editable mode
RUN git clone --depth 1 https://github.com/NousResearch/hermes-agent.git /app/hermes-agent \
    && pip install --no-cache-dir -e /app/hermes-agent

# 2. Clone and install Hermes WebUI dependencies
RUN git clone --depth 1 https://github.com/nesquena/hermes-webui.git /app/hermes-webui \
    && pip install --no-cache-dir -r /app/hermes-webui/requirements.txt

# 3. Configure environment for Render's user-namespaced runtime (writable /tmp paths)
ENV HOME="/tmp/hermes-home" \
    HERMES_WEBUI_AGENT_DIR="/app/hermes-agent" \
    HERMES_WEBUI_STATE_DIR="/tmp/hermes-webui" \
    HERMES_WEBUI_DEFAULT_WORKSPACE="/tmp/workspace" \
    HERMES_WEBUI_HOST="0.0.0.0" \
    HERMES_WEBUI_PORT="8787" \
    PORT="8787" \
    PYTHONUNBUFFERED="1"

WORKDIR /app/hermes-webui
EXPOSE 8787

# Ensure writable runtime directories exist at boot, then launch the server directly
CMD ["sh", "-c", "mkdir -p /tmp/hermes-home/.hermes /tmp/hermes-webui /tmp/workspace && exec /app/venv/bin/python server.py --host 0.0.0.0 --port ${PORT:-8787}"]
