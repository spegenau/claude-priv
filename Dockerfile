FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
      git curl ca-certificates build-essential ripgrep pkg-config libssl-dev \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m dev
USER dev
WORKDIR /home/dev
RUN mkdir -p /home/dev/.claude-config /home/dev/target

# Claude Code (native installer)
RUN curl -fsSL https://claude.ai/install.sh | bash
# Rust toolchain for building Rust projects
RUN curl https://sh.rustup.rs -sSf | sh -s -- -y

ENV PATH="/home/dev/.local/bin:/home/dev/.cargo/bin:${PATH}"
# Keep login and config in one directory so they persist in the volume
ENV CLAUDE_CONFIG_DIR=/home/dev/.claude-config

WORKDIR /workspace
