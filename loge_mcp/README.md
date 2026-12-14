# Loge.Mcp

The languages, engines and libraries registered with Loge as a Model Context Protocol server, revision 2026-07-28. An agent lists the engines, keeps sources and outcomes under handles, runs engines on them and chains translations by handle, so that a translation's output reaches the next engine without passing through the model.

Tools: `catalogue`, `source`, `run`, `search_library`, `read_library`. Resources: `loge://handles/{handle}` and `loge://libraries/{library}/{+name}`, with completion of the library arguments.

`Loge.Mcp.handle/2` answers one decoded JSON-RPC message; `Loge.Mcp.Stdio.serve/1` is the stdio transport.

## Running the server

The server serves the language packages installed beside it. A script, `loge_mcp.exs`:

```elixir
Mix.install([
  {:loge_mcp, "~> 0.1.1"},
  {:loge_tptp, "~> 0.1.1"},
  {:loge_dimacs, "~> 0.1.1"},
  {:loge_asp, "~> 0.1.1"},
  {:loge_prolog, "~> 0.1.1"},
  {:loge_egglog, "~> 0.1.1"},
  {:loge_smtlib, "~> 0.1.1"}
])

Loge.Mcp.Stdio.serve()
```

Settings are made in the script before `serve/1`, such as `Loge.configure!(Loge.Dimacs.Engines.Kissat, executable: "/opt/kissat/bin/kissat")`. Run the script once in a terminal, `elixir loge_mcp.exs < /dev/null`: `Mix.install/2` prints to standard output while it compiles, and an MCP client reads standard output. Then, for Claude Code:

```fish
claude mcp add loge -- elixir (realpath loge_mcp.exs)
```

## License

MIT; see `LICENSE`.
