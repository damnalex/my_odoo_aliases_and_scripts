FROM --platform=linux/amd64 ubuntu:24.04

# Prevent interactive prompts during apt installations
ENV DEBIAN_FRONTEND=noninteractive

# Install Python, PostgreSQL, and editor dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    python3 \
    python3-pip \
    python3-venv \
    postgresql \
    postgresql-contrib \
    curl \
    git \
    ripgrep \
    sudo \
    nano \
    iptables \
    libcap2-bin \
    gnupg \
    ca-certificates \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 22.x (Required for both Claude Code and Copilot CLI)
RUN mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install GitHub Copilot CLI globally (Claude Code disabled for now)
# RUN npm install -g @anthropic-ai/claude-code@2.1.316
RUN npm install -g @github/copilot@1.0.105

# The Neovim config uses vim.pack, which requires Neovim 0.12.
RUN curl -fsSL -o /tmp/nvim.tar.gz https://github.com/neovim/neovim/releases/download/v0.12.7/nvim-linux-x86_64.tar.gz \
    && echo "bb488a65a18b75c4bf35f128ac91b962eab845ba0e89685f33609b70f6090a12  /tmp/nvim.tar.gz" | sha256sum -c - \
    && tar -xzf /tmp/nvim.tar.gz -C /opt \
    && ln -s /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim \
    && rm /tmp/nvim.tar.gz

RUN curl -fsSL -o /tmp/tree-sitter.gz https://github.com/tree-sitter/tree-sitter/releases/download/v0.26.3/tree-sitter-linux-x64.gz \
    && echo "4f65c8d9ba32a3e37198302569b3306f037f12d8313e3f28cdf1b80c9f2b3a3a  /tmp/tree-sitter.gz" | sha256sum -c - \
    && gzip -dc /tmp/tree-sitter.gz > /usr/local/bin/tree-sitter \
    && chmod +x /usr/local/bin/tree-sitter \
    && rm /tmp/tree-sitter.gz

# Install the language servers enabled by the Neovim config.
RUN python3 -m venv /opt/language-servers \
    && /opt/language-servers/bin/pip install --no-cache-dir ruff==0.17.6 ty==1.2.0 \
    && ln -s /opt/language-servers/bin/ruff /usr/local/bin/ruff \
    && ln -s /opt/language-servers/bin/ty /usr/local/bin/ty

RUN curl -fsSL -o /tmp/lua-ls.tar.gz https://github.com/LuaLS/lua-language-server/releases/download/3.19.2/lua-language-server-3.19.2-linux-x64.tar.gz \
    && echo "93ad326b10f6c00911dd8c450fa098332dbd8f9f45d1052f5636a2d54479b947  /tmp/lua-ls.tar.gz" | sha256sum -c - \
    && mkdir -p /opt/lua-language-server \
    && tar -xzf /tmp/lua-ls.tar.gz -C /opt/lua-language-server \
    && ln -s /opt/lua-language-server/bin/lua-language-server /usr/local/bin/lua-language-server \
    && rm /tmp/lua-ls.tar.gz

# This server release matches the Odoo Neovim client pinned in nvim-pack-lock.json.
RUN curl -fsSL -o /tmp/odoo-ls.tar.gz https://github.com/odoo/odoo-ls/releases/download/1.2.1/odoo-linux-x86_64-1.2.1.tar.gz \
    && echo "e02e3feeda14b7917208effcd50da761dfd12f51bbd04b5fb96bc01441dfcffd  /tmp/odoo-ls.tar.gz" | sha256sum -c - \
    && curl -fsSL -o /tmp/typeshed.zip https://github.com/odoo/odoo-ls/releases/download/1.2.1/typeshed.zip \
    && echo "2a1a45b07c114cc49b918710bf415cb985da11af4096190982b4254a4dcbef5e  /tmp/typeshed.zip" | sha256sum -c - \
    && mkdir -p /opt/odoo-ls/typeshed \
    && tar -xzf /tmp/odoo-ls.tar.gz -C /opt/odoo-ls \
    && unzip -q /tmp/typeshed.zip -d /opt/odoo-ls/typeshed \
    && ln -s /opt/odoo-ls/odoo_ls_server /usr/local/bin/odoo_ls_server \
    && rm /tmp/odoo-ls.tar.gz /tmp/typeshed.zip

COPY host-open.sh /usr/local/bin/xdg-open
COPY nvim-container.lua /etc/xdg/nvim/plugin/ai-sandbox.lua
COPY nvim-setup.lua /tmp/nvim-setup.lua
COPY --from=nvim-config . /opt/ai-sandbox/home/.config/nvim/
ENV AI_SANDBOX=1
RUN chmod +x /usr/local/bin/xdg-open \
    && HOME=/opt/ai-sandbox/home nvim --headless -u NONE \
        -c "lua vim.pack.add({}, { confirm = false })" \
        -c 'if v:errmsg != "" | cquit 1 | endif' -c 'qa!' \
    && make -C /opt/ai-sandbox/home/.local/share/nvim/site/pack/core/opt/telescope-fzf-native.nvim \
    && HOME=/opt/ai-sandbox/home nvim --headless \
        -c 'lua dofile("/tmp/nvim-setup.lua")' -c 'qa!' \
    && rm /tmp/nvim-setup.lua

ENV BROWSER=/usr/local/bin/xdg-open
ENV EDITOR=nvim

# Prepare mount points for the project and state
RUN mkdir -p /workspace /state
WORKDIR /workspace

# Add the initialization script
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/bin/bash"]
