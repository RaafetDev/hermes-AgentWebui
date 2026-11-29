FROM python:3.12-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    build-essential \
    ffmpeg \
    libatomic1 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN python -m venv /app/venv
ENV PATH="/app/venv/bin:$PATH"
RUN pip install --no-cache-dir --upgrade pip setuptools wheel

# 1. Clone and install NousResearch Hermes Agent (including extras/requirements)
RUN git clone --depth 1 https://github.com /app/hermes-agent \
    && if [ -f /app/hermes-agent/requirements.txt ]; then pip install --no-cache-dir -r /app/hermes-agent/requirements.txt; fi \
    && (pip install --no-cache-dir -e "/app/hermes-agent[all]" || pip install --no-cache-dir -e /app/hermes-agent)

# 2. Clone and install Hermes WebUI dependencies
RUN git clone --depth 1 https://github.com /app/hermes-webui \
    && pip install --no-cache-dir -r /app/hermes-webui/requirements.txt

# 3. Verify AIAgent imports cleanly during the Docker build (exposes exact ImportError in build logs)
RUN PYTHONPATH="/app/hermes-agent:/app/hermes-webui" /app/venv/bin/python -c "import sys; sys.path.insert(0, '/app/hermes-agent'); from run_agent import AIAgent; print('AIAgent verified:', AIAgent)"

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

CMD ["sh", "-c", "mkdir -p /tmp/hermes-home/.hermes /tmp/hermes-webui /tmp/workspace && exec /app/venv/bin/python server.py --host 0.0.0.0 --port ${PORT:-8787}"]
