# Loge

One interface to logic engines: sources in, an outcome out. A language package registers a language, its analyzers and its engines; an engine solves a source, checks one, or translates it into another language under a stated semantic relation. `Loge.run!/3` runs one, and its outcome can be the input of the next.

The languages come in their own packages: `loge_tptp`, `loge_dimacs`, `loge_asp`, `loge_prolog`, `loge_egglog`, `loge_smtlib`. `kino_loge` gives them Livebook smart cells.

## Installation

```elixir
def deps do
  [
    {:loge, "~> 0.1.1"}
  ]
end
```

Documentation: <https://hexdocs.pm/loge>.

## License

MIT; see `LICENSE`.
