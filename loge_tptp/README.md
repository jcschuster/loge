# Loge.Tptp

TPTP for [Loge](https://hexdocs.pm/loge): the TPTP language linted by `tptp`, one engine per `atp_client` backend (SystemOnTPTP, StarExec, local executables, Isabelle), the verifiers of the TPTP World, translations between TPTP's dialects and into DIMACS, Prolog and SMT-LIB, and an index of the TPTP library.

SystemOnTPTP and StarExec are remote services. `LocalExec` and `Clausify` run executables you install, and `Isabelle` a local Isabelle or a configured server.

## Installation

```elixir
def deps do
  [
    {:loge_tptp, "~> 0.1.1"}
  ]
end
```

Documentation: <https://hexdocs.pm/loge_tptp>.

## License

MIT; see `LICENSE`.
