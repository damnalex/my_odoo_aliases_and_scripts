#!/usr/bin/env bash
set -euo pipefail

image=${1:-ai-sandbox}
test_dir=$(cd "$(dirname "$0")" && pwd)
state=$(docker volume create)
trap 'docker volume rm "$state" >/dev/null' EXIT

args=(--rm --cap-add=NET_ADMIN -v "$state:/state" -v "$test_dir:/tests:ro")
if [ "${AI_SANDBOX_TEST_SKIP_FIREWALL:-0}" = 1 ]; then
    args+=(-e FIREWALL_DONE=1)
fi

docker run "${args[@]}" "$image" bash /tests/in-container.sh
docker run "${args[@]}" "$image" bash -c '
    set -e
    grep -Fxq -- "-- sandbox smoke-test marker" "$HOME/.config/nvim/init.lua"
    test "$(cat "$HOME/.local/share/nvim/smoke-marker")" = plugins-preserved
    test "$(cat "$HOME/.copilot/smoke-marker")" = auth-state-preserved
    echo "Persistent editor and authentication state OK"
'
