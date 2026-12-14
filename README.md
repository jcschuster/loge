# Loge

Loge [ˈloːʒə] is a collection of **log**ic **e**ngines for Elixir.

## MCP server

`loge_mcp.exs` serves this checkout's language packages to an MCP client over stdio (`loge_mcp`). `loge_mcp.sh` starts it: in the container `.claude/Containerfile` builds, directly; on the host, through `podman exec` in the running container that has this checkout at `/workspace`. From the checkout's root, on either side:

```fish
claude mcp add --scope user loge -- (pwd)/loge_mcp.sh
```

The first run compiles the packages; run `./loge_mcp.sh < /dev/null` once so that the client does not wait for it. `Mix.install/2` keeps what it compiled and does not see later edits: after changing a package, run `env MIX_INSTALL_FORCE=1 elixir loge_mcp.exs < /dev/null` in the container.
