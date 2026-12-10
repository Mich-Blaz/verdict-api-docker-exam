# first stage: extract uv necessary files from the uv image
FROM python:3.12-slim-trixie AS build
COPY --from=ghcr.io/astral-sh/uv:0.9.2 /uv /bin/uv
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never
WORKDIR /app
COPY pyproject.toml uv.lock ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-install-project --no-dev
COPY app/ ./app/
COPY data/ ./data/
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev

# second stage: create the final image
FROM python:3.12-slim-trixie AS final
RUN apt-get update \
 && apt-get upgrade -y \
 && apt-get install -y --no-install-recommends curl \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build --chown=appuser:appuser /app /app
RUN useradd --create-home --uid 1000 appuser
ENV PATH="/app/.venv/bin:$PATH" \
    HF_HOME=/home/appuser/.cache/huggingface \
    # J'ai ajouter ce FASTEMBED path car cela me paraissait plus pertinent et de forcer à pas mettre dans tmp/...
    FASTEMBED_CACHE_PATH=/home/appuser/.cache/huggingface/fastembed
# Ici je construis le folde rpour que l'app user ne souit aps refuser d'éccrire dedans!
RUN mkdir -p /home/appuser/.cache/huggingface/fastembed \
    && chown -R appuser:appuser /home/appuser/.cache
USER appuser
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1
ENTRYPOINT ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
