# Verification of the translations of `loge_smtlib`

The record of the status check of OUTLINE §9 on the TPTP library: `mix test --only
status` in `loge_verification` (`test/loge/verification/library_test.exs`), with `$TPTP`
the root of the library and the judges on `PATH`. The library has no SMT-LIB problems,
so a TPTP problem reaches the engine through the translations of `loge_tptp` named
below, and its recorded status predicts the answer on the output. Problems are drawn as
for `loge_tptp` (`loge_tptp/VERIFICATION.md`): the first 20 the chain translates, or
runs past the deadline of 30 s on; a problem outside the fragment of any engine of the
chain is counted as outside. An undecided case is a judge that timed out or gave up, or
a translation past the deadline; it is not agreement.

This is evidence on a corpus, not a proof of the translations.

## 2026-12-10, `loge_smtlib` 0.1.1

TPTP v10.0.0. Vampire 5.1.0 (`--mode casc`, then `--saturation_algorithm fmb`, 10 s and
2000 MB each), Princess snapshot-2026-05-20 (`-timeout=5000`), z3 5.3.3 (`-T:20`,
`-dimacs`). Problems per check: 20.

### Status

| Engine   | Forms    | Reached through              | Judge    | Agree | Disagree | Undecided | Outside |
| -------- | -------- | ---------------------------- | -------- | ----: | -------: | --------: | ------: |
| `Tptp`   | FOF, CNF | `Smtlib`                     | Vampire  |    19 |        0 |         1 |       5 |
| `Tptp`   | TF       | `Smtlib`                     | Princess |     9 |        0 |        11 |      20 |
| `Dimacs` | CNF      | `Ground`, `Dimacs`, `Dimacs.Smtlib` | z3 |    16 |        0 |         4 |     160 |

Undecided: as for 0.1.0. `Tptp` under Vampire LAT099-1; under Princess ARI406_1,
COM003_1, DAT334_23, HWV040_5, HWV045_3, HWV046_3, NUM858_1, PUZ031_10, SWW024_1,
SWW589_2, SWX072_1; `Dimacs` NLP120-1, SYN507-1, SYN876-1, SYN878-1.

## 2026-12-01, `loge_smtlib` 0.1.0

TPTP v10.0.0. Vampire 5.1.0 (`--mode casc`, then `--saturation_algorithm fmb`, 10 s and
2000 MB each), Princess snapshot-2026-05-20 (`-timeout=5000`), z3 5.3.3 (`-T:20`,
`-dimacs`). Problems per check: 20.

### Status

| Engine   | Forms    | Reached through              | Judge    | Agree | Disagree | Undecided | Outside |
| -------- | -------- | ---------------------------- | -------- | ----: | -------: | --------: | ------: |
| `Tptp`   | FOF, CNF | `Smtlib`                     | Vampire  |    19 |        0 |         1 |       5 |
| `Tptp`   | TF       | `Smtlib`                     | Princess |     9 |        0 |        11 |      20 |
| `Dimacs` | CNF      | `Ground`, `Dimacs`, `Dimacs.Smtlib` | z3 |    16 |        0 |         4 |     160 |

Undecided: `Tptp` under Vampire LAT099-1; under Princess ARI406_1, COM003_1, DAT334_23,
HWV040_5, HWV045_3, HWV046_3, NUM858_1, PUZ031_10, SWW024_1, SWW589_2, SWX072_1;
`Dimacs` NLP120-1, SYN507-1, SYN876-1, SYN878-1, on which `Ground` runs past the
deadline.

The TF0 outputs are judged by Princess, not Vampire, which refutes satisfiable problems
over `$int` (`UPSTREAM.md`). Princess decides no problem over `$real`. The differential
check does not apply: SystemB4TPTP has no reference tool for a translation out of
SMT-LIB.
