FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
      git curl ca-certificates build-essential ripgrep pkg-config libssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Slide / office toolchain: LibreOffice for headless rendering (pptx/docx/xlsx -> pdf),
# fonts metric-compatible with MS Office, PDF/image tools, Python and Node.js
RUN apt-get update && apt-get install -y --no-install-recommends \
      libreoffice-impress libreoffice-writer libreoffice-calc \
      fontconfig fonts-liberation2 fonts-crosextra-carlito fonts-crosextra-caladea \
      fonts-dejavu fonts-noto-core fonts-noto-color-emoji \
      poppler-utils imagemagick qpdf \
      python3 python3-pip python3-venv \
      nodejs npm \
    && fc-cache -f \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m dev
USER dev
WORKDIR /home/dev
RUN mkdir -p /home/dev/.claude-config /home/dev/target

# Python packages in a venv owned by dev (avoids PEP 668, lets Claude pip install more without root)
RUN python3 -m venv /home/dev/.venv \
    && /home/dev/.venv/bin/pip install --no-cache-dir \
         python-pptx "markitdown[pptx,docx,pdf]" Pillow openpyxl python-docx pypdf
# Global npm packages in dev's home
RUN npm config set prefix /home/dev/.npm-global \
    && npm install -g pptxgenjs \
    && npm cache clean --force

# Claude Code (native installer)
RUN curl -fsSL https://claude.ai/install.sh | bash
# Rust toolchain for building Rust projects
RUN curl https://sh.rustup.rs -sSf | sh -s -- -y

ENV PATH="/home/dev/.local/bin:/home/dev/.cargo/bin:/home/dev/.venv/bin:/home/dev/.npm-global/bin:${PATH}"
ENV NODE_PATH=/home/dev/.npm-global/lib/node_modules
# LibreOffice: headless rendering backend, no X server needed
ENV SAL_USE_VCLPLUGIN=svp
# Keep login and config in one directory so they persist in the volume
ENV CLAUDE_CONFIG_DIR=/home/dev/.claude-config

# Copies the host's Git identity (GIT_USER_NAME / GIT_USER_EMAIL) into the container on start
COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

WORKDIR /workspace
