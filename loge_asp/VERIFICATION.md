# Verification of the translations of `loge_asp`

The record of the status check of OUTLINE §9 on the TPTP library: `mix test --only
status` in `loge_verification` (`test/loge/verification/library_test.exs`), with `$TPTP`
the root of the library and the judges on `PATH`. The library has no ASP problems, so a
TPTP problem reaches the engine through the translations named below, and its recorded
status predicts the answer on the output. Problems are drawn as for `loge_tptp`
(`loge_tptp/VERIFICATION.md`): the first 20 the chain translates, or runs past the
deadline of 30 s on; a problem outside the fragment of any engine of the chain is
counted as outside. An undecided case is a judge that timed out or gave up, or a
translation past the deadline or its own time limit; it is not agreement.

This is evidence on a corpus, not a proof of the translations.

## 2026-12-10, `loge_asp` 0.1.1

TPTP v10.0.0. z3 5.3.3 (`-T:20 -dimacs`); clingo 5.8.3 bundled with clingo_elixir 0.1.0 grounds for
`Dimacs` (its `time_limit`, 10 s). Problems per check: 20.

### Status

| Engine   | Program                    | Reached through                       | Judge | Agree | Disagree | Undecided | Outside |
| -------- | -------------------------- | ------------------------------------- | ----- | ----: | -------: | --------: | ------: |
| `Dimacs` | a choice per atom          | `Ground`, `Dimacs`, `Dimacs.Asp`      | z3    |    16 |        0 |         4 |     160 |
| `Dimacs` | Horn clauses as rules      | `Tptp.Prolog`, `Prolog.Asp`           | z3    |    13 |        0 |         7 |    2006 |

Undecided: choices NLP120-1, SYN507-1, SYN876-1, SYN878-1, on which `Ground` runs past
the deadline; Horn clauses MSC015-1.022, PLA031-1.002, PLA031-1.003, PUZ036-1.005,
PUZ037-1, PUZ037-2, PUZ037-3, as for 0.1.0.

## 2026-12-01, `loge_asp` 0.1.0

TPTP v10.0.0. z3 5.3.3 (`-T:20 -dimacs`); clingo 5.8.2 bundled with clingo_elixir
1b5d4ab grounds for `Dimacs` (its `time_limit`, 10 s). Problems per check: 20.

### Status

| Engine   | Program                    | Reached through                       | Judge | Agree | Disagree | Undecided | Outside |
| -------- | -------------------------- | ------------------------------------- | ----- | ----: | -------: | --------: | ------: |
| `Dimacs` | a choice per atom          | `Ground`, `Dimacs`, `Dimacs.Asp`      | z3    |    16 |        0 |         4 |     160 |
| `Dimacs` | Horn clauses as rules      | `Tptp.Prolog`, `Prolog.Asp`           | z3    |    13 |        0 |         7 |    2006 |

Undecided: choices NLP120-1, SYN507-1, SYN876-1, SYN878-1, on which `Ground` runs past
the deadline; Horn clauses MSC015-1.022, PLA031-1.002, PLA031-1.003, PUZ036-1.005,
PUZ037-1, PUZ037-2, PUZ037-3. Which of these grounding ran past 10 s on and which z3
left undecided is not recorded.

The differential check does not apply: SystemB4TPTP has no reference tool for a
translation out of ASP.
