#!/bin/sh
set -eu

checkout=$(cd "$(dirname "$0")" && pwd -P)
set -- elixir --erl +Bd /workspace/loge_mcp.exs

if [ "$checkout" = /workspace ]; then
    exec "$@"
fi

container=$(podman ps --quiet --filter "volume=$checkout:/workspace" | head -n 1)

if [ -z "$container" ]; then
    echo "No running container has $checkout at /workspace; start one with claude-env." >&2
    exit 1
fi

exec podman exec --interactive "$container" "$@"
