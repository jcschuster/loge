# Verification of the translations of `loge_dimacs`

The record of the status check of OUTLINE §9 on the TPTP library: `mix test --only
status` in `loge_verification` (`test/loge/verification/library_test.exs`), with `$TPTP`
the root of the library and the judges on `PATH`. The library has no DIMACS problems, so
a TPTP problem reaches the engine through `Loge.Tptp.Engines.Ground` and
`Loge.Tptp.Engines.Dimacs`, and its recorded status predicts the answer on the output.
Problems are drawn as for `loge_tptp` (`loge_tptp/VERIFICATION.md`): the first 20 the
chain translates, or runs past the deadline of 30 s on; a problem outside the fragment
of any engine of the chain is counted as outside. An undecided case is a judge that
timed out or gave up, or a translation past the deadline; it is not agreement.

This is evidence on a corpus, not a proof of the translations.

## 2026-12-10, `loge_dimacs` 0.1.1

TPTP v10.0.0. Vampire 5.1.0 (`--mode casc`, then `--saturation_algorithm fmb`, 10 s and
2000 MB each), z3 5.3.3 (`-T:20`), clingo 5.8.3 bundled with clingo_elixir 0.1.0
(`time_limit: 30`). Problems per check: 20.

### Status

| Engine   | Reached through   | Judge   | Agree | Disagree | Undecided | Outside |
| -------- | ----------------- | ------- | ----: | -------: | --------: | ------: |
| `Tptp`   | `Ground`, `Dimacs` | Vampire |    16 |        0 |         4 |     160 |
| `Smtlib` | `Ground`, `Dimacs` | z3      |    16 |        0 |         4 |     160 |
| `Asp`    | `Ground`, `Dimacs` | clingo  |    16 |        0 |         4 |     160 |

Undecided in each: NLP120-1, SYN507-1, SYN876-1 and SYN878-1, on which `Ground` runs past
the deadline.

## 2026-12-01, `loge_dimacs` 0.1.0

TPTP v10.0.0. Vampire 5.1.0 (`--mode casc`, then `--saturation_algorithm fmb`, 10 s and
2000 MB each), z3 5.3.3 (`-T:20`), clingo 5.8.2 bundled with clingo_elixir 1b5d4ab
(`time_limit: 30`). Problems per check: 20.

### Status

| Engine   | Reached through   | Judge   | Agree | Disagree | Undecided | Outside |
| -------- | ----------------- | ------- | ----: | -------: | --------: | ------: |
| `Tptp`   | `Ground`, `Dimacs` | Vampire |    16 |        0 |         4 |     160 |
| `Smtlib` | `Ground`, `Dimacs` | z3      |    16 |        0 |         4 |     160 |
| `Asp`    | `Ground`, `Dimacs` | clingo  |    16 |        0 |         4 |     160 |

Undecided in each: NLP120-1, SYN507-1, SYN876-1 and SYN878-1, on which `Ground` runs past
the deadline, as in the `Ground`, `Dimacs` row of `loge_tptp/VERIFICATION.md`.

Not checked on the library: `WcnfAsp` and `QdimacsSmtlib`, whose inputs no TPTP
translation produces. The differential check does not apply: SystemB4TPTP has no
reference tool for a translation out of DIMACS.
