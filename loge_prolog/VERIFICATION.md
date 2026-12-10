# Verification of the translations of `loge_prolog`

The record of the status check of OUTLINE §9 on the TPTP library: `mix test --only
status` in `loge_verification` (`test/loge/verification/library_test.exs`), with `$TPTP`
the root of the library and the judges on `PATH`. The library has no Prolog problems, so
a TPTP problem reaches the engine through `Loge.Tptp.Engines.Prolog`, and its recorded
status predicts the answer on the output. Problems are drawn as for `loge_tptp`
(`loge_tptp/VERIFICATION.md`): the first 20 the chain translates, or runs past the
deadline of 30 s on; a problem outside the fragment of any engine of the chain is
counted as outside. An undecided case is a judge that timed out or gave up, or a
translation past the deadline; it is not agreement.

This is evidence on a corpus, not a proof of the translations.

## 2026-12-10, `loge_prolog` 0.1.1

TPTP v10.0.0. Vampire 5.1.0 (`--mode casc`, then `--saturation_algorithm fmb`, 10 s and
2000 MB each); clingo 5.8.3 bundled with clingo_elixir 0.1.0 (`time_limit: 30`); egglog 3.0.0
bundled with egglog_elixir 0.3.0 (killed past 30 s). Problems per check: 20. The first
complete record.

### Status

| Engine   | Reached through | Judge   | Agree | Disagree | Undecided | Outside |
| -------- | --------------- | ------- | ----: | -------: | --------: | ------: |
| `Tptp`   | `Tptp.Prolog`   | Vampire |    20 |        0 |         0 |      73 |
| `Asp`    | `Tptp.Prolog`   | clingo  |    16 |        0 |         4 |    2006 |
| `Egglog` | `Tptp.Prolog`   | egglog  |     9 |        0 |        11 |    2006 |

Undecided: `Asp` PUZ036-1.005, PUZ037-1, PUZ037-2, PUZ037-3; `Egglog` MSC015-1.022,
PLA031-1.001, PLA031-1.002, PLA031-1.003, PUZ036-1.005, PUZ037-1, PUZ037-2, PUZ037-3,
SYN041-1, SYN302-1.003, SYN916-1.

## 2026-12-01, `loge_prolog` 0.1.0

TPTP v10.0.0. Vampire 5.1.0 (`--mode casc`, then `--saturation_algorithm fmb`, 10 s and
2000 MB each). Problems per check: 20.

### Status

| Engine   | Reached through | Judge   | Agree | Disagree | Undecided | Outside |
| -------- | --------------- | ------- | ----: | -------: | --------: | ------: |
| `Tptp`   | `Tptp.Prolog`   | Vampire |    20 |        0 |         0 |      73 |

Not run: `Asp` under clingo (bundled 5.8.2, `time_limit: 30`) and `Egglog` under egglog
(killed past 30 s). The run was stopped during `Asp` when the machine ran low on memory;
`Egglog` did not start. This version has no complete record.

The differential check does not apply: SystemB4TPTP has no reference tool for a
translation out of Prolog.
