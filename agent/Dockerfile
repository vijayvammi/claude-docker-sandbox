FROM node:22-bookworm-slim

# curl for Graph calls, ca-certificates to trust the MITM CA at runtime,
# gosu to drop from root to the non-root user after CA setup.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates gosu \
    && rm -rf /var/lib/apt/lists/*

# Claude Code — the "agent in the box".
# NOTE: verify this package name for your Claude Code version; swap if needed.
RUN npm install -g @anthropic-ai/claude-code

# The base image already has a non-root `node` user (uid 1000). Claude Code
# refuses --dangerously-skip-permissions as root, so we run as `node`.
ENV HOME=/home/node

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Entry runs as root (to trust the CA), then drops to `node` to exec the command.
ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
