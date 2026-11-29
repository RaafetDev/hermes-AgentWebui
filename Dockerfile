
# syntax=docker/dockerfile:1

FROM python:3.12-slim

# ==================================================
# 1. System dependencies
# ==================================================
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    build-essential \
    ffmpeg \
    libatomic1 \
    && rm -rf /var/lib/apt/lists/*

# ==================================================
# 2. Application workspace
# ==================================================
WORKDIR /app

# ==================================================
# 3. Python virtual environment
# ==================================================
RUN python -m venv /app/venv

ENV PATH="/app/venv/bin:$PATH"

RUN pip install --no-cache-dir --upgrade \
    pip \
    setuptools \
    wheel

# ==================================================
# 4. Install Hermes Agent
# ==================================================
RUN git clone --depth 1 \
    https://github.com/NousResearch/hermes-agent.git \
    /app/hermes-agent \
    && if [ -f /app/hermes-agent/requirements.txt ]; then \
        pip install --no-cache-dir \
        -r /app/hermes-agent/requirements.txt; \
    fi \
    && ( \
        pip install --no-cache-dir -e "/app/hermes-agent[all]" \
        || pip install --no-cache-dir -e /app/hermes-agent \
    )

# ==================================================
# 5. Additional runtime dependencies
# ==================================================
RUN pip install --no-cache-dir \
    python-dotenv \
    ruamel.yaml \
    psutil \
    httpx \
    openai

# ==================================================
# 6. Install Hermes WebUI
# ==================================================
RUN git clone --depth 1 \
    https://github.com/nesquena/hermes-webui.git \
    /app/hermes-webui \
    && if [ -f /app/hermes-webui/requirements.txt ]; then \
        pip install --no-cache-dir \
        -r /app/hermes-webui/requirements.txt; \
    fi

# ==================================================
# 7. Verify dependencies
# ==================================================
RUN python -c "\
import openai; \
import psutil; \
import httpx; \
import dotenv; \
from ruamel.yaml import YAML; \
print('All runtime dependencies verified successfully')"

# ==================================================
# 8. Verify Hermes Agent
# ==================================================
RUN PYTHONPATH="/app/hermes-agent:/app/hermes-webui" \
    python -c "\
from run_agent import AIAgent; \
print('AIAgent verified:', AIAgent)"

# ==================================================
# 9. Runtime environment
# ==================================================
ENV HOME="/tmp/hermes-home" \
    HERMES_WEBUI_AGENT_DIR="/app/hermes-agent" \
    HERMES_WEBUI_STATE_DIR="/tmp/hermes-webui" \
    HERMES_WEBUI_DEFAULT_WORKSPACE="/tmp/workspace" \
    HERMES_WEBUI_HOST="0.0.0.0" \
    HERMES_WEBUI_PORT="8787" \
    PYTHONUNBUFFERED="1"

# ==================================================
# 10. WebUI working directory
# ==================================================
WORKDIR /app/hermes-webui

EXPOSE 8787

# ==================================================
# 11. Start Hermes WebUI
# ==================================================
CMD ["sh", "-c", "mkdir -p /tmp/hermes-home/.hermes /tmp/hermes-webui /tmp/workspace && exec /app/venv/bin/python server.py --host 0.0.0.0 --port ${PORT:-8787}"]
