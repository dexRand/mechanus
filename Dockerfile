# syntax=docker/dockerfile:1
FROM debian:bookworm-slim

# Bump this to update OpenCode, then rebuild: docker compose build --no-cache
ARG OPENCODE_VERSION=2.6.7

RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates git jq bash \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://opencode.ai/install | bash -s -- --version "${OPENCODE_VERSION}"
ENV PATH="/root/.opencode/bin:${PATH}"

# Verify the pinned version.
RUN opencode --version

# The MECHANUS agents and skill, installed like on any other computer.
WORKDIR /mechanus
COPY install.sh opencode.json AGENTS.md ./
COPY agents/ ./agents/
COPY skills/ ./skills/
COPY bin/ ./bin/
RUN ./install.sh opencode

# Workspace: mount your project repos here.
RUN mkdir -p /workspace

# Entrypoint injects provider API keys from env into the global config.
COPY docker/entrypoint.sh /usr/local/bin/mechanus-entrypoint
RUN chmod +x /usr/local/bin/mechanus-entrypoint
ENTRYPOINT ["mechanus-entrypoint"]

EXPOSE 4096

# Default: web UI + API server (OpenCode 2's `serve`).
CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]
