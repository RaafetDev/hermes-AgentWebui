# syntax=docker/dockerfile:1
FROM python:3.12-slim

# ---- System dependencies ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    build-essential \
    ffmpeg \
    libatomic1 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# ---- Python venv ----
RUN python -m venv /app/venv
ENV PATH="/app/venv/bin:$PATH"
RUN pip install --no-cache-dir --upgrade pip setuptools wheel

# ---- 1. Hermes Agent (NousResearch, official) ----
RUN git clone --depth 1 https://github.com/NousResearch/hermes-agent.git /app/hermes-agent \
    && if [ -f /app/hermes-agent/requirements.txt ]; then \
         pip install --no-cache-dir -r /app/hermes-agent/requirements.txt; \
       fi \
    && (pip install --no-cache-dir -e "/app/hermes-agent[all]" \
        || pip install --no-cache-dir -e /app/hermes-agent)

# ---- 1b. Runtime deps not covered by the extras ----
RUN pip install --no-cache-dir python-dotenv

# ---- 2. Hermes WebUI (nesquena, official) ----
#    If you use your own fork instead, replace the URL below.
RUN git clone --depth 1 https://github.com/nesquena/hermes-webui.git /app/hermes-webui \
    && if [ -f /app/hermes-webui/requirements.txt ]; then \
         pip install --no-cache-dir -r /app/hermes-webui/requirements.txt; \
       fi

# ---- 3. Verify AIAgent imports cleanly during build (fails build early if broken) ----
RUN PYTHONPATH="/app/hermes-agent:/app/hermes-webui" /app/venv/bin/python -c \
    "import sys; sys.path.insert(0, '/app/hermes-agent'); from run_agent import AIAgent; print('AIAgent verified:', AIAgent)"

# ---- Runtime config ----
ENV HOME="/tmp/hermes-home" \
    HERMES_WEBUI_AGENT_DIR="/app/hermes-agent" \
    HERMES_WEBUI_STATE_DIR="/tmp/hermes-webui" \
    HERMES_WEBUI_DEFAULT_WORKSPACE="/tmp/workspace" \
    HERMES_WEBUI_HOST="0.0.0.0" \
    PYTHONUNBUFFERED="1"

# Render injects $PORT at runtime — never hardcode it
ENV HERMES_WEBUI_PORT="8787" \
    PORT="8787"

WORKDIR /app/hermes-webui
EXPOSE 8787

CMD ["sh", "-c", "mkdir -p /tmp/hermes-home/.hermes /tmp/hermes-webui /tmp/workspace \
    && exec /app/venv/bin/python server.py --host 0.0.0.0 --port ${PORT:-8787}"]
