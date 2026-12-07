#!/usr/bin/env bash
set -euo pipefail

python3 /tests/test-host-open.py /usr/local/bin/xdg-open

test "$AI_SANDBOX" = 1
for sandbox in unset 0; do
    env_args=(-u AI_SANDBOX)
    if [ "$sandbox" != unset ]; then
        env_args=("AI_SANDBOX=$sandbox")
    fi
    env "${env_args[@]}" nvim --headless \
        -c 'lua assert(vim.fn.exists(":Copilot") == 0, "Copilot loaded outside the sandbox"); assert(require("telescope"), "Telescope did not load")' \
        -c 'if v:errmsg != "" | cquit 1 | endif' -c 'qa!'
done

mkdir -p /tmp/lsp-smoke/python /tmp/lsp-smoke/lua \
    /tmp/lsp-smoke/odoo/odoo/odoo/addons /tmp/lsp-smoke/odoo/odoo/addons
cat > /tmp/lsp-smoke/python/pyproject.toml <<'EOF'
[project]
name = "sandbox-lsp-smoke"
version = "0.1.0"
EOF
cat > /tmp/lsp-smoke/python/example.py <<'EOF'
import math

answer: int = "not an integer"
EOF
cat > /tmp/lsp-smoke/lua/.luarc.json <<'EOF'
{}
EOF
cat > /tmp/lsp-smoke/lua/example.lua <<'EOF'
local answer = 42
print(answer)
EOF
touch /tmp/lsp-smoke/odoo/odoo/odoo/__init__.py \
    /tmp/lsp-smoke/odoo/odoo/odoo/addons/__init__.py
cat > /tmp/lsp-smoke/odoo/odoo/odoo/release.py <<'EOF'
version_info = (19, 0, 0, FINAL, 0, '')
EOF
cat > /tmp/lsp-smoke/odoo/odools.toml <<'EOF'
[[config]]
name = "main"
odoo_path = "/tmp/lsp-smoke/odoo/odoo"
addons_paths = []
python_path = "/usr/bin/python3"
EOF
cat > /tmp/lsp-smoke/odoo/example.py <<'EOF'
answer = 42
print(answer)
EOF

for project in python lua odoo; do
    cd "/tmp/lsp-smoke/$project"
    file=example.py
    if [ "$project" = lua ]; then
        file=example.lua
    fi
    TEST_LSP_PROJECT=$project nvim --headless "$file" \
        -c 'lua dofile("/tests/nvim-lsp.lua")' -c 'qa!'
done

printf '%s\n' '-- sandbox smoke-test marker' >> "$HOME/.config/nvim/init.lua"
printf '%s\n' plugins-preserved > "$HOME/.local/share/nvim/smoke-marker"
mkdir -p "$HOME/.copilot"
printf '%s\n' auth-state-preserved > "$HOME/.copilot/smoke-marker"
