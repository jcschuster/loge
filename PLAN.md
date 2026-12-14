# Loge — Execution Plan

Design reference: `OUTLINE.md`. Phases 1 to 4 are ordered by how much new parsing each
needs; phases 2 and 4 can run beside 3. Phases 5 to 9 follow the scope of OUTLINE §0, in
order: core contracts, cells, the existing languages, translations, new formalisms. Each
phase has one gate that must pass before the next starts. Phase 10 needs phases 5 and 6
only and can run beside 7 to 9; phase 11 extends the package of phase 2 and needs phase
5; phase 12 needs phase 5 and, for its Prolog and TPTP ends, phase 8's formula type;
phase 13 needs phases 5 and 6 only. Phase 9 is not planned. Phase 14 needs phases 8 and
12 and follows the verification suites of phase 12. Phase 15 needs phases 5 and 13 only.
Phase 0 is issue-only and nothing waits on its answers.

## Phase 0 — Upstream issues and PRs

Recorded in `UPSTREAM.md`, each with what Loge does without it.

## Phase 1 — Core + TPTP parity

Goal: everything KinoAtpClient does, on the new architecture, with no TPTP-specific code
in `kino_loge`.

### `loge`

- [x] `Loge.Language`, `Loge.Analyzer`, `Loge.Engine` behaviours with typespecs and moduledocs (see OUTLINE §3)
- [x] `Loge.Input` protocol (+ `BitString` impl)
- [x] `Loge.Diagnostic`, `Loge.Range` (Kino line/column format, `from_offsets/3`), `Loge.Analysis`, `Loge.Outcome`, `Loge.Config.Field`, `Loge.Control`
- [x] `Loge.Analyzer.run_all/3` with crash containment
- [x] `Loge.Registry` (config + `Loge.register/1`; `:persistent_term`; `Code.ensure_loaded?` guards)
- [x] `Loge.Run` (`Task.Supervisor`; `async/1` cancels the work when the caller dies)
- [x] `Loge.Application` registering configured modules and starting `Loge.Run`
- [x] ExUnit: fake language + fake engine exercising registry, run_all containment, cancellation-on-death
- [x] Includes: `Loge.Source`, `Loge.source/2`, `includes:` option, `Loge.Engine.to_source/4` with binding variables
- [x] `Loge.run!/3`, `Loge.Error`, `Loge.Engine.to_source/4`; `format_error/1` callback replaces per-engine `to_source/2`
- [x] Published docs skeleton (`ex_doc`), `mix format`, `--warnings-as-errors`

### `loge_tptp`

- [x] `Loge.Tptp.Language` over `Tptp.analyze/2` (`Tptp.Analysis` as `native`; spans via `Loge.Range.from_offsets/3`; `editor_language` `"tptp"`, the key of `codemirror-lang-tptp` in the editor bundle)
- [x] No analyzers: `Tptp.analyze/2` applies `Tptp.Lint`, and `tptp` makes TPTP4X obsolete
- [x] Engines, one per AtpClient backend: `Loge.Tptp.Engines.SystemOnTptp` (controls: system select, dynamic from `SystemOnTptp.systems/1`; time limit), `StarExec`, `LocalExec`, `Isabelle` (control: proof method with presets)
- [x] Generated source: core `Loge.Engine.to_source/4` (replaces the per-engine port of `KinoAtpClient.AtpSolver.render_source/2`)
- [x] Error-message table ported from `KinoAtpClient.AtpSolver.format_reason/1` (`Loge.Tptp.Backend.format_error/1`)
- [x] `Loge.Input` impls for `Tptp.File`, `Tptp.Unit`
- [x] Includes: `Loge.Tptp.Includes` (includes map, then `Tptp.Resolver.Http`); findings inside an include placed on its directive; engines send inlined units
- [x] `Application.start/2` registers language, analyzers, engines
- [x] Tests against fixtures; no network in CI (SystemOnTPTP against a local HTTP stub, LocalExec against a fixture prover script)

### `kino_loge`

- [x] `KinoLoge.Cell` (name "Logic Engine"): language/engine selects, controls from `controls/0`, bundled editor, diagnostics drawn in the editor and listed under it; state in `KinoLoge.Setup`
- [x] `KinoLoge.ConfigCell`: form from `config_schema/0` of every registered engine; `verify/1` probe with status indicator; `Loge.configure!/2` and the `configure/1` callback apply the settings; secrets by Livebook secret name
- [x] `Kino.Render` impl for `Loge.Outcome`: verdict from core `Loge.Verdict` (tptp's SZS page texts), views, raw output in an Output tab
- [x] Includes: definitions cell (no engine, `name = Loge.source(...)`); `scan_binding/3` for linting; generated includes from `include_names/1` + `Loge.Variable`
- [x] Debounced lint via `Loge.Run` (`Loge.lint/3`); total `handle_event/3`; source attr persisted on every change
- [x] Decided: Kino 0.19.1 has no self-evaluation API; the cell is evaluated as any cell, no Solve button
- [x] Hand-written JS for the cell chrome; the editor is the one bundle (`assets/editor.js` → `lib/assets/editor.js`)
- [x] Outcome rendering: raw output and text views as terminal text (monospace, bounded height); graph views drawn by `Kino.Mermaid`

### Gate

- [x] All KinoAtpClient features reproduced in a notebook under `notebooks/tptp.livemd` (smoke-test notebook exists; to be checked in Livebook)
- [x] `rg -i tptp kino_loge/lib -g '*.ex'` returns nothing

### Editor (spike done, OUTLINE §7)

- [x] CodeMirror 6 bundle with `codemirror-lang-tptp`, Livebook's dark theme, inline diagnostics, grammar switched with the language
- [x] Collaboration: `@codemirror/collab`, the cell as authority, `KinoLoge.ChangeSet`; convergence simulated, Elixir checked against CodeMirror
- [x] Run in Livebook with two browsers: sync, persistence across restart, notebook shortcuts from inside the editor
- [x] Evaluation right after typing: the `ctx.handleSync` handler resolves when the cell has confirmed the client's edits
- [x] Search and replace (Ctrl+F); brackets coloured by nesting depth from the syntax tree (`closedBy`)
- [x] Ctrl+Enter, Shift+Enter and Ctrl+Shift+Enter left to Livebook: the editor's keymap claims them before `defaultKeymap` inserts a line, and the keydown still reaches Livebook (OUTLINE §7). Driven in jsdom; to be checked in Livebook
- [x] `.devcontainer` built with Podman; the bundle rebuilt in it
- [x] Highlighted output: `KinoLoge.Code` for text views in a language; TPTP engines emit SZS output blocks as TPTP text
- [x] `{:titled, title, view}` view; an output block is titled by its dataform (`CNFRefutation`, `FiniteModel`)
- [x] Text views in their language from the other engines: clingo's models as ASP facts under `% Answer: n`, a `(get-model)` response as the solver's SMT-LIB text (z3 5.3.3 and cvc5 1.4.2 run here). Decided: Prolog's answers stay a table per query, a column per variable, which a text view would only flatten; what a program prints is not Prolog. To be checked in Livebook
- [ ] Remote cursors and selections: waits on Kino telling a cell when a client leaves (`UPSTREAM.md`); without it a cursor outlives its client
- [ ] Light theme and the user's editor settings: checked, `ctx` offers none and the iframe cannot read Livebook's local storage (OUTLINE §7); waits on Livebook passing them (`UPSTREAM.md`)
- [x] CI: the `editor` job builds the bundle after `npm ci` on Node 26 and fails when `lib/assets/editor.js` differs from the committed one. Its steps run here from a clean `npm ci` and reproduce the bundle byte for byte; to be checked on the first CI run
- [x] Grammars, each a Lezer grammar in its own repository, then one import in `assets/editor.js` and the language's `editor_language/0`: SWI-Prolog, egglog, DIMACS, SMT-LIB, ASP
- [ ] Publish 0.1.1 of `loge`, then with `LOGE_HEX=1` of `loge_tptp`, `loge_dimacs`, `loge_asp`, `loge_prolog`, `loge_egglog`, `loge_smtlib` and `kino_loge` (each builds with `mix hex.build`; the rudof packages wait for rudof_elixir on Hex, UPSTREAM.md); the notebooks and `tutorials/tptp.livemd` install from Hex, `loge_turtle`, `loge_sparql` and `loge_shex` from the tag `v0.1.1`; KinoAtpClient README points here

## Phase 2 — DIMACS, ASP (cheap breadth)

### `loge_dimacs`

- [x] Lexer/linter in Elixir (header, clause terminators, variable range) with offsets: `Loge.Dimacs.Cnf.parse/1`, codes `DIMACS001`–`DIMACS007`
- [x] Engine `Loge.Dimacs.Engines.Clasp` (`Clingo.Dimacs.solve!` on the formula as `Loge.Dimacs.Cnf` renders it; `models` control, `0` for all); cancellation tested. Runs the `clingo` executable since phase 11
- [x] No Picosat engine: picosat_elixir cannot cancel a run; CaDiCaL and Kissat run as executables instead (phase 11)
- [x] SZS mapping: satisfiable/unsatisfiable/unknown + `{:models, …}` view (a literal per variable); raw output in SAT competition format

### `loge_asp`

- [x] Linter: grounding by the bundled `clingo` executable (`--outf=3 --solve-limit=0 --time-limit=10`), not the NIF (OUTLINE §6); `Loge.Asp.Messages` reads its messages, `note:` lines as related positions, codes from clingo's `--warn` classes
- [x] clingo runs under `Loge.Executable` (killed with its caller or the node; tested in `loge`)
- [x] Engine `Loge.Asp.Engines.Clingo` (`--outf=2`): `models` control (unset: clingo's default, which runs an optimisation to its optimum), `time_limit` (`:timeout`); models view of shown atoms; `OPTIMUM FOUND` adds an `optimum found` badge
- [x] `to_source/2`: covered by core `Loge.Engine.to_source/4`
- [x] Engine ids unique across packages: the DIMACS engine is `Loge.Dimacs.Engines.Clasp` (`:clasp`)
- [x] Includes: `#include` resolves files only; a definitions cell cannot be included yet (needs a language-side resolution like TPTP's). Done in phase 7
- [x] Highlighting: `codemirror-lang-asp`

### Gate

- [x] A second language works with one added dependency and no change to `loge` or `kino_loge` (ASP needed one language-neutral fix in `kino_loge`: an empty integer field unsets a control without a default. Both: `notebooks/dimacs.livemd` and `notebooks/asp.livemd` cells generate, solve and render through `KinoLoge.Setup` and `KinoLoge.Outcome` under `Mix.install`; to be checked in Livebook)

## Phase 3 — Prolog, egglog, local Isabelle

### `loge`

- [x] Decided: no `session/0` callback and no `Loge.SessionSupervisor`; runs are independent, shared resources are node-wide (OUTLINE §5)
- [x] `Loge.Tptp.IsabelleServer`: local Isabelle server started on first use when no password is configured, killed with the node by a Port watchdog; a session per run; Isabelle settings no longer required
- [x] `Loge.Guard`: release outside-BEAM resources when the caller dies (now also used by `loge_asp`)
- [x] `Loge.Peer`: call in a fresh peer node stopped with the caller, for uninterruptible NIFs
- [x] `Loge.Outcome.szs` optional (`nil` where SZS does not describe the result; badge view instead); the cell shows the verdict only when present. Superseded by `Loge.Status` (phase 10)

### `loge_prolog`

- [x] Linter in Prolog (`priv/loge.pl`): `read_term/3` loop over the program file, `op/3` directives applied, syntax errors (all) and singletons on the variable; character offsets converted to byte offsets
- [x] Engine `Loge.Prolog.Engines.Swipl`: fresh `swipl` per run, lint then consult then goal; controls `goal`, `answers` (0 = all), `time_limit` (per answer); badge `true`/`false`/`consulted`, SZS only for `:timeout`; table of bindings written by `term_string/3`; printed output captured as raw
- [x] Cancellation: `Loge.Guard` kills the `swipl` process; tested
- [x] Highlighting: `codemirror-lang-swipl`
- [x] Includes (`:- [defs].`, `:- include(defs).`) from definitions cells. Done in phase 7

### `loge_egglog`

- [x] Linter via `Egglog.parse/1` with its structured location (first parse error; no type errors, see phase 0)
- [x] Engine `Loge.Egglog.Engines.Egglog` over `Egglog.Program` in a `Loge.Peer`; `{:graph, mermaid}` view (`Egglog.Snapshot.to_mermaid/1` of a JSON snapshot) with the `graph` control; badge `completed`/`check failed`, no SZS status; cancellation tested
- [x] Includes (`(include "…")`) from definitions cells. Done in phase 7
- [x] Errors egglog places as it runs (type error, unbound name, shadowing, unreadable or unparsable include) are `{:invalid_program, diagnostics}` of the engine, through egglog_elixir 0.3.0's `error_details`

### Gate

- [ ] A cancelled run ends: met for every engine, the DIMACS ones by killing the solver's process since phase 11 (tested); to be checked in Livebook
- [ ] The local Isabelle server is gone after the Livebook runtime stops: tested with `System.halt/0`; to be checked in Livebook
- [ ] Non-TPTP outcomes render through the closed view set: `notebooks/prolog.livemd` and `notebooks/egglog.livemd` cells rendered through `KinoLoge.Outcome` under `Mix.install` with all language packages; to be checked in Livebook

## Phase 4 — SMT-LIB

### `loge_smtlib`

- [x] S-expression reader with byte spans (`Loge.Smtlib.Sexp`, `SMTLIB001`–`005`) + command-level lint (`Loge.Smtlib.Commands`, `SMTLIB101`–`105`; unknown commands are warnings)
- [x] Engines `Loge.Smtlib.Engines.Z3` (`-smt2 <file>`), `Cvc5` (`--lang smt2 --produce-models --incremental <file>`) over `Loge.Executable`; `executable` setting (PATH by default), `time_limit` control killing the solver; solver errors as a diagnostics view positioned from z3's/cvc5's messages
- [x] Responses read as S-expressions: one `check-sat` → SZS; several → table of results, no SZS; models → table views
- [x] Tests against a fake solver; real z3/cvc5 tests tagged and run when on PATH (run here with z3 5.3.3, cvc5 1.4.2)
- [ ] CI: install z3 and cvc5 so the tagged tests run

### Gate

- [x] First Port-only engine; reusable as the template for kissat/cadical/Vampire: `Loge.Executable` in core (also replaces `loge_asp`'s runner; kills the tool when the node halts)

## Phase 5 — Tasks and outputs (`loge`)

Goal: the contracts of OUTLINE §0 and §3 in core, tested with fakes, before any package
uses them. The former phase 5, an MCP server, is deferred: OUTLINE §10 says what the
libraries hold ready for it, and the cross-cutting list below keeps that tested.

### `loge`

- [x] `t:Loge.Engine.task/0` and `c:Loge.Engine.task/0`; fakes for a solve, a check and a translate engine in `test/support/fakes.ex`
- [x] `Loge.Outcome.output` (`Loge.Source.t() | nil`); `problem` gains `:translation` and `:verification`; `Loge.Verdict.of/2` describes both (a description for every problem kind but `:satisfiability`), with a legend for a translation; `VerifiedBad` in the negative tone
- [x] `Loge.Input` for `Loge.Outcome`: its output, else its raw text with no language
- [x] `Loge.Engine.to_source/4`: `input` as text or as a variable (an atom); `references` with `includes:` and `bind:`; doctests for a bound run, a run on a variable, and includes
- [x] `Loge.Registry.language/1` and `engine/1` (id as an atom or its string form; no atom is made), `translations/0`; `register/1` rejects a second module with an id its kind holds
- [x] `Loge.Control.cast/2`, moved from the private `cast/2` of `KinoLoge.Setup`, with its tests
- [x] Moduledocs of `Loge` and `Loge.Engine` state the three tasks
- [x] Sources carry their includes: `Loge.source/3` with `includes:`, `Loge.Source.to_source/3` with `includes:` and `bind:`, `Loge.Source.closure/2`
- [x] `Loge.run!/3` raises `ArgumentError` for an option that is not a control, a setting or `:includes`, and for an input in a language the engine does not read

### Language packages

- [x] Every engine of phases 1–4 declares `task/0` as `:solve`
- [x] Every time limit is `time_limit`, in seconds: SystemOnTPTP, StarExec and LocalExec renamed, mapped by `Loge.Tptp.Backend.time_limit/2`; the notebooks follow. `:library` stays an option of the TPTP engines' `run/2` and of `analyze/2`, a seam for tests; `Loge.run!/3` does not take it

### Gate

- [x] In `loge`'s tests the outcome of the fake translator is the input of the fake solver through `Loge.run!/3`, and the registry finds both by string id (`test/loge/consumer_test.exs`)
- [x] Cancellation tests unchanged; `mix dialyzer` clean in every package

## Phase 6 — Source cell and Engine cell (`kino_loge`)

Goal: two cells by what they produce (OUTLINE §4), linked by variable names.

- [x] `KinoLoge.Editor`: the collaborative source and the lint loop, taken out of `KinoLoge.Cell`; both cells use it
- [x] `KinoLoge.SourceCell` ("Logic Source"): language, variable name (default from `Kino.SmartCell.prefixed_var_name/2`), editor, diagnostics; source `name = Loge.source(:lang, "…", includes: %{…})`; a setup struct of its own (`KinoLoge.SourceSetup`)
- [x] `KinoLoge.Cell` always has an engine: the `engine: nil` clauses and the definitions mode leave `KinoLoge.Setup` and `cell.js`; only languages with an engine are offered
- [x] Engine select grouped by task; a translation's option names its target language
- [x] Input: this cell's editor, or a bound input of a language the engine accepts (a source, or an outcome with an output), shown read-only; attr `"input"`; a chosen input no longer bound stays listed as not bound; the select is hidden while the editor is the only choice
- [x] Result name, optional; attr `"variable"`; source `name = Loge.run!(…)`
- [x] `KinoLoge.Setup` reads ids and control values through `Loge.Registry.language/1`, `engine/1` and `Loge.Control.cast/2`
- [x] `KinoLoge.Outcome`: the output as text in its language, after the views; a translation's verdict with the legend "Ax: the input, C: the output"
- [x] JS for both cells (`cell.js`, `source_cell.js`, shared `editing.js`), driven in jsdom against a stand-in for the cell; the bundle is unchanged (its read-only `viewer()` shows a bound input), so not rebuilt
- [x] `loge_tptp` resolves includes against `Loge.Source.closure/2`, so a source run or included from any cell brings its own includes
- [x] Notebooks: definitions cells become Source cells. No migration code; the notebooks in `notebooks/` are regenerated (the stored source of every TPTP cell equals the one its attrs generate)

### Gate

- [x] `rg -i tptp kino_loge/lib -g '*.ex'` returns nothing
- [ ] In Livebook: a Source cell and an Engine cell that includes it; an Engine cell whose input is another's result; editing the first marks the second stale (to be checked in Livebook)

## Phase 7 — Existing languages on the new contracts

Goal: no part of a problem outside a source, and results that flow on, with the six
languages that exist.

### `loge_tptp`

- [x] Prover outcomes carry `output`: the derivation of a solved problem, else its interpretation, as TPTP source (`AtpClient.Result.derivation/1`, `interpretation/1`); the text views of what the system printed remain only when neither reads
- [x] `Loge.Tptp.Engines.Verify`, task `:check`, over `AtpClient.verify/2`: GDV for a derivation, AGMV for an interpretation; `:verified_good` or `:verified_bad`, `problem: :verification`; tests against a local HTTP stub. Not run against SystemOnTSTP itself
- [x] Before that: read in `deps/atp_client` how `AtpClient.verify/2` is given a derivation or an interpretation that arrives as text. It is not: it takes a `Tptp.Derivation`, an `AtpClient.Interpretation` or a `Result`. The engine parses the text and sends what `AtpClient.Interpretation.from_file/2` reads as an interpretation, the rest as a `Tptp.Derivation`

### `loge_prolog`

- [x] Queries are the `?- Goal.` terms of the source, answered in order; the `goal` control goes; one `{:titled, "?- Goal.", {:table, …}}` view per query with bindings, and with several queries a badge for each without; a source without a query is consulted only. One query gives `:yes`, `:no` or `:timeout`, none or several `:success`; a query that raises ends the run with `{:error, {:prolog, message}}`
- [x] A query whose cleanup outlasts the time limit: swi_elixir v0.1.1 (`2d4e10c` and the release) kills `swipl` with `:port_timeout` instead of answering the next query from a fresh `swipl` without the program (`existence_error(procedure, loge:solve/2)` with v0.1.0); the query is `:timeout` (completion `:killed`) and ends the run, the status still that of the program's queries; such a consult is `{:error, :timeout}`
- [x] `priv/loge.pl` reports the position of each query's goal, so the engine consults the rest and asks each query. The bridge consults paths only and cannot skip terms (`SWI.load/3`, `bridge.pl`), so a `user:term_expansion/2` clause drops the queries while consulting; the lint no longer reports a query's variables as singletons; consulting no longer warns of them in the raw output either, a `user:message_hook/3` clause dropping the `singletons(Term, _)` warning SWI-Prolog prints of a query as it reads it, before expansion
- [x] Includes from Source cells (the open item of phase 3): `Loge.Prolog.Includes` reads `:- [name].`, `include/1`, `consult/1`, `ensure_loaded/1`; each source of the closure whose name is a word is written as `<name>.pl` beside the program

### `loge_asp`, `loge_egglog`

- [x] Includes from Source cells (the open items of phases 2 and 3): `Loge.Asp.Includes` and `Loge.Egglog.Includes` read the directives; the sources are written beside the program (`Loge.Executable` gains `:files` and a directory per run) or into egglog's working directory, a directory of the run's in its peer; the ASP lint grounds with them

### Gate

- [ ] `notebooks/demo.livemd`: prove a TPTP problem, bind the result, verify it in a second cell; a Prolog program in a Source cell and two cells that include it and ask one query each. The cells are there, their code regenerated from their attrs with each cell's `to_source/1`; outside Livebook the Prolog, ASP, egglog and DIMACS cells of `demo`, `prolog`, `asp` and `egglog` were evaluated in order and gave the expected verdicts. Not run: the SystemOnTPTP and Verify cells (remote services), Isabelle and z3 (not installed here). To be checked in Livebook
- [x] No control holds part of a problem (the Prolog `goal` was the one)

## Phase 8 — Translations, verified

Goal: the TPTP translations (OUTLINE §8), each with its verification (OUTLINE §9). A
translation is not done before its record exists.

### Probe (record the findings in OUTLINE §6)

- [x] Vampire 5.1.0: the flags and the output of `--mode clausify` on FOF with a conjecture (its negation, the roles, what preprocessing removes, the exit status of an error)

### `loge_tptp`

- [x] `Loge.Tptp.Formula`: terms, atoms, connectives, quantifiers; read from `Tptp.Node`, printed through `Tptp.Printer.Canonical`; round-trip property. `fof` and `cnf` only: TF0 is not read
- [x] `Loge.Tptp.Clause` and `Loge.Tptp.Translation`, what the translations share
- [x] `Loge.Tptp.Engines.Clausify`: FOF → CNF by Vampire through `Loge.Executable`, with an `executable` setting; an output that is not all `cnf` is an error. Tested with fake executables, and against Vampire 5.1.0 from its release archive (tagged `:vampire`, run when on `PATH`)
- [x] `Loge.Tptp.Engines.Ground`: clauses with no function symbol of arity above 0 → their ground instances over the constants; equations are kept, as the instances of a clause with equality are sound without the equality axioms
- [x] `Loge.Tptp.Engines.Dimacs`: ground clauses without equality → DIMACS, with the atom table
- [x] `Loge.Tptp.Engines.Smtlib`: FOF and CNF → SMT-LIB in `UF`. z3 5.3.3 answered the outputs for a theorem and a non-theorem `unsat` and `sat`, by hand, not in the suite
- [x] Between the dialects: `Fof` (CNF → FOF), `Tff` (FOF, CNF → TF0), `Thf` (FOF, CNF → TH0) and `Untyped` (monomorphic TF0 → FOF by type guards), over `Loge.Tptp.Signature` and `Loge.Tptp.Typing`; `Formula` reads `tff` formulas. Every output parses with `tptp` in its dialect (a property for the first three). Vampire 5.1.0 gave the input and each output the same status on eight problems, by hand, except two satisfiable TH0 outputs it timed out on
- [x] TF0 → SMT-LIB and TF0 → TH0: `Smtlib` and `Thf` take monomorphic TF0 through `Loge.Tptp.Translation.typed/1`, a type as a sort and as a `$tType` declaration
- [x] TPTP arithmetic ↔ SMT-LIB with `Int` and `Real`, in Elixir: `Loge.Tptp.Engines.Smtlib` takes `$int` and `$real` in `tff` statements (logic `UFNIRA`), `Loge.Smtlib.Engines.Tptp` takes `Int` and `Real`; `$rat` and the operations SMT-LIB lacks are `:inappropriate`. Of the 695 TF0 problems of `Problems/ARI` (v10.0.0), 496 are in the fragment; z3 5.3.3 gave 472 the answer their status predicts, timed out or answered `unknown` on 24 (20 s), and contradicted none (by a script, before the status suite existed). `loge_verification`: the round trip SMT-LIB → TF0 → SMT-LIB agrees with z3 on the input at 100 runs; Vampire 5.1.0 on the TF0 output disagrees, by a fault of Vampire (`UPSTREAM.md`)
- [ ] THF → a lower dialect, and TF0 with arithmetic → FOF: no engine
- [x] `Loge.Tptp.Engines.Prolog`: Horn CNF without equality → Prolog. The output was not consulted by SWI-Prolog from `loge_tptp`
- [x] `:inappropriate` with diagnostics for input outside each fragment
- [x] Properties with StreamData (a test-only dependency), in `mix test`: the formula round trip, the number and groundness of instances, the clauses of the DIMACS output
- [x] Verification suite tagged `:verification`, excluded in `test_helper.exs`: status (TPTP headers), differential (ECNF, EGround); `--only status` and `--only differential` run one each. `test/loge/tptp/verification_test.exs` over `test/support/verification.ex`; a translation past 30 s is undecided (`Ground` on a problem with too many instances). Run 2026-11-20 at 20 problems with Vampire 5.1.0 and z3 5.3.3, recorded in `VERIFICATION.md`: no disagreement. It found that `Loge.Tptp.Formula` took a `$o` variable in the place of a formula (TXF, NUM680_8) for an atom, on which `Untyped` raised; now not a first-order formula. EGround printed no clauses for 16 of the 20 `Ground` problems, so that check is mostly undecided
- [x] `loge_tptp/VERIFICATION.md` for 0.1.0: status and differential, no disagreement; to be run again for the version published

### Gate

- [ ] `notebooks/demo.livemd`: one FOF problem whose Skolemisation introduces constants only, through Clausify, Ground, Dimacs and clasp in four cells; the SAT verdict agrees with a prover's on the original. Outside Livebook the chain ran on a theorem and on a non-theorem, with `Loge.run!/3` in `loge_tptp` and clasp in `loge_dimacs`: unsatisfiable and satisfiable. The notebook cells are not written
- [x] The record shows no disagreement (2026-11-20)

## Phase 9 — Course formalisms (not planned)

Decided 2026-12-01: non-classical TPTP is not planned, neither as a language of its own
nor through `Loge.Tptp.Engines.Embed` or the standard translation of modal logic.
Description logics are out of scope until davfuenmayor provides an Elixir binding of a
DL reasoner (decided 2026-11-20); then its concrete syntax decides the language. The
semantic web is phase 10.

## Phase 10 — Statuses, roles and the semantic web

Goal: Turtle, SPARQL, SHACL and ShEx (OUTLINE §0, §3) through rudof_elixir. Needs phases
5 and 6 only. Statuses and roles are the two core changes it brings; both come first.

Not in this phase: RDFS and OWL entailment (rudof has none), validation against an
endpoint, RDF syntaxes other than Turtle.

### Statuses (`loge`, every package)

- [x] `Loge.Status`: the ontology's values and `:yes`, `:no`, `:conformant`, `:nonconformant`, each with name, description and tone (OUTLINE §3)
- [x] `Loge.Outcome.szs` becomes `status`, never `nil`; `Loge.Verdict.of/2` and `KinoLoge.Outcome` read `Loge.Status`; the `preserves` of a task is a `Loge.Status.t()`
- [x] `loge_prolog`: `true` → `:yes`, `false` → `:no`, `consulted` → `:success`. `loge_egglog`: `completed` → `:success`, `check failed` → `:no`. `loge_smtlib`: a script with no or several `check-sat` → `:success`; one `check-sat` the solver stopped before answering → `:input_error` with a solver error, `:stopped` without. Their verdict badges go; clingo's `optimum found` stays
- [x] Notebooks: no generated source changed, so none regenerated; the expected verdicts in their prose and `outcome.status` in `demo.livemd` updated (to be checked in Livebook); `mix dialyzer` clean in every package

### Roles (`loge`, `kino_loge`)

- [x] `Loge.Role` and `c:Loge.Engine.roles/0`; every existing engine returns `[]`
- [x] `Loge.run!/3` takes role keys as options, and raises `ArgumentError` for a missing required role and for a value in a language the role does not list (a value without a language, a binary, passes, as an input does)
- [x] `roles:` in `Loge.Engine.to_source/4`, rendered before the controls; names through `Loge.Variable.quoted!/1`, which `bind:` now uses too
- [x] `KinoLoge.Cell`: one select per role over the bound inputs of its languages, the widget of the input select; attr `"roles"`. `cell.js` driven in jsdom with stand-ins for the editor modules; to be checked in Livebook
- [x] A fake engine with a required and an optional role in both `test/support/fakes.ex`

### Probe (the agent determines; record the findings in OUTLINE §6)

Run with a checkout of rudof_elixir as a path dependency of a scratch project.

- [x] The linux x86_64 bundle loads in this environment (Debian trixie, glibc 2.41, OTP 29; this container is not NixOS); rudof_elixir's own `mix test` passes 120 of 123, the three failures needing Graphviz `dot` for images. Not tried: `.devcontainer` (no podman here) and the NixOS host, where Livebook runs (OUTLINE §6)
- [x] Time of a `Loge.Peer` start plus a first `Rudof` call (about 335 ms, 445 ms the first time), and of a parse in the node itself (SPARQL 0.1 ms, ShExC 1 ms, Turtle as data 176 ms of CPU whatever its size); a killed caller leaves the node answering, but its native work keeps a core busy; in a peer it ends
- [x] The error text of each reader for a broken input: Turtle, SPARQL, ShExC, ShapeMap. Line and column are 1-based and count code points; only Turtle gives a range (end exclusive); SPARQL gives the furthest point its parser reached, ShExC and ShapeMap the start of the production that failed (OUTLINE §6)
- [x] The shape of the diagnostics of `Rudof.Session.check_shex_schema/3` (`{:ok, {valid?, text}}`, no structure), and of the maps `Rudof.query/3`, `Rudof.validate_shacl/3` and `Rudof.validate_shex/4` return (OUTLINE §6)
- [x] Against which prefixes a shape map is read: its nodes against the data's, its shape labels against the schema's; it has none of its own and is read only once both are loaded. So `c:Loge.Language.analyze/2` receives roles as it receives includes: a contract change to design before `loge_shex`
- [x] Whether `Rudof.validate_shacl/3` with one text as data and as shapes validates a graph against the shapes it contains: it does
- [x] Which endpoint names rudof's default configuration knows (`UniProt`, `togoid`, `mardi`, `Wikidata_qlever`, `DBpedia`, `Wikidata`), and how a URL is given: `read_endpoint/2` takes a name, case-insensitively, or the URL; observed against a local server only
- [x] From these: Turtle and SPARQL lint in the node; ShExC and shape-map lint in a peer with a deadline, as a schema's `IMPORT` is fetched without a timeout; runs in a peer, and a time limit ends a run by ending its peer

### `loge_turtle`

- [x] `Loge.Turtle.Language` (`:turtle`, `.ttl`): lint by rudof's reader, its first error, positioned from the message (`Loge.Turtle.Messages`, character columns through `Loge.Range.from_characters/3`); in the node
- [x] `Loge.Turtle.Engines.Shacl`, task `:check`: the source is the shapes graph, the role `data` is optional; `:conformant` or `:nonconformant`; a table of the results (focus node, path, value, shape, constraint, severity, message); the validation report as Turtle `output`; in a `Loge.Peer` with `time_limit`

### `loge_sparql`

- [x] `Loge.Sparql.Language` (`:sparql`, `.rq`): lint by rudof's query reader, in the node; one character where the reader stopped
- [x] `Loge.Sparql.Engines.Query`, task `:solve`: required role `data`. `SELECT` → a table, and `:yes` or `:no`; `ASK` → `:yes` or `:no`; `CONSTRUCT` and `DESCRIBE` → `:success` with the graph as Turtle `output`; raw output rudof's CSV; in a `Loge.Peer` with `time_limit`
- [x] `Loge.Sparql.Engines.Endpoint`: the same on an endpoint named by an `endpoint` control (a `:text` with the names of rudof's configuration as suggestions, read from `Rudof.Session.config/1`: `list_endpoints/1` needs loaded data); no role; tested against a local stub only

### `loge_shex`

- [x] `Loge.Shex.Languages.Shexc` (`:shex`, `.shex`) and `Loge.Shex.Languages.ShapeMap` (`:shapemap`, `.sm`), both linted by rudof's readers in a `Loge.Peer` stopped after 10 s (a schema's `IMPORT` is fetched without a timeout). A shape map's lint takes the roles `schema` and `data` (`analyze/2`'s `:roles`), and only its syntax without them. One package, two languages: a shape map is ShEx's own notation and has no use without a schema
- [x] `Loge.Shex.Engines.Validate`, task `:check`: the source is the shape map, the roles `schema` and `data` are required; `:conformant` when every pair is, else `:nonconformant`; a table of node, shape, status and details; in a `Loge.Peer` with `time_limit`

### Editor

- [x] Evaluate `codemirror-lang-sparql` and `codemirror-lang-turtle` against what the bundle needs (highlight tags, `closedBy`/`openedBy` on brackets); take, fork or write. Taken (OUTLINE §7): both highlight, but only Turtle's `[ ]` carry `closedBy`; upstream rows in phase 0
- [x] ShExC and ShapeMap grammars, each a Lezer grammar in its own repository, as the five of phase 1: `codemirror-lang-shex` and `codemirror-lang-shapemap` 0.1.2, every token tagged and every bracket with `closedBy`. Samples parsed and highlighted in Node only; to be checked in Livebook
- [x] Imports in `kino_loge/assets/editor.js`; `npm run build` (Turtle, SPARQL, ShExC, ShapeMap). `.devcontainer` aligned with the image this container's Node comes from (`node:26-trixie`, user `node`); not run here

### Gate

- [x] `notebooks/rdf.livemd`: a Turtle Source cell; a `SELECT` over it; a `CONSTRUCT` bound to a name and queried by a further cell; SHACL with a `data` role and with the shapes inside the data; a ShEx schema in a Source cell with two shape-map cells; one endpoint query. Every cell evaluated in order outside Livebook with the expected verdicts, but the endpoint query (Wikidata; not sent); to be checked in Livebook
- [x] A section of `notebooks/demo.livemd` (Turtle, SPARQL, SHACL), its cells evaluated outside Livebook; to be checked in Livebook
- [x] The three packages needed no change in `loge` or `kino_loge` beyond statuses and roles, and two more in `loge`: a deadline for `Loge.Peer.call/4` (`timeout:`), and `Loge.Range.from_characters/3`; roles reach `analyze/2`, and the Engine cell lints with them
- [x] The packages are built and tested on linux x86_64 only, the one platform rudof_elixir ships a bundle for: without it rudof_elixir does not compile, so there is nothing to tag. CI runs them (ubuntu-latest, x86_64)

## Phase 11 — The DIMACS family

Goal: the dialects of DIMACS (OUTLINE §0) as languages of `loge_dimacs`, each with a
solver, highlighted by the one grammar of `codemirror-lang-dimacs`.

- [x] `codemirror-lang-dimacs` 0.2.0 in the bundle: one grammar for every dialect, named `"dimacs"` by each language
- [x] Readers by offset: `Loge.Dimacs.Text` (lines and tokens), `Loge.Dimacs.Clauses` (DIMACS CNF and QDIMACS 1.1 with its prefix rules), `Loge.Dimacs.Wcnf` (both formats of the MaxSAT Evaluations); codes `DIMACS001`–`DIMACS015`
- [x] A language per problem, as an engine reads one (OUTLINE §3): `Loge.Dimacs.Languages.Cnf` (`:dimacs`), `Wcnf` (`:wcnf`), `Qdimacs` (`:qdimacs`)
- [x] clasp through the bundled `clingo` executable (`--mode=clasp`): `Clasp` on CNF (`models`, `time_limit`), `ClaspMaxsat` on WCNF, rendered with `p wcnf` as clasp reads no other (`optimum found` and cost badges); the caller's death kills the process (tested on `/proc`)
- [x] `Cadical`, `Kissat` on CNF and `Depqbf` on QDIMACS (`--qdo --no-dynamic-nenofex`; a partial certificate view), executables with an `executable` setting and a `time_limit` that kills them; tested with fake solvers, and against CaDiCaL 3.0.1, Kissat 4.0.4 and DepQBF 6.03 built here (tagged, run when on `PATH`)
- [x] `notebooks/dimacs.livemd`: CaDiCaL, Kissat, MaxSAT, two QBF cells and a QDIMACS lint; its DIMACS cells and those of `demo.livemd` regenerated from their attrs; every cell evaluated outside Livebook with the expected outcomes; to be checked in Livebook
- [ ] XOR clauses (`x` lines under `p cnf`): a language with CryptoMiniSat, which nixpkgs has
- [ ] KNF (`p knf`, cardinality constraints): a language with Cardinality-CDCL
- [ ] DQDIMACS (`d` lines): a language with Pedant or HQS
- [ ] iCNF (`p inccnf`, cubes): CaDiCaL reads it; a language once what a run answers per cube is decided

### Gate

- [x] The family needed no change in `loge`, and in `kino_loge` only the grammar's version

## Phase 12 — Translations between the other languages

Goal: the edges of OUTLINE §8 outside `loge_tptp`, each in the package of its source
language. Needs phase 5 only.

### `loge_dimacs`

- [x] `Tptp`, `Smtlib`, `Asp` on DIMACS CNF; `WcnfAsp` on WCNF; `QdimacsSmtlib` on QDIMACS, over `Loge.Dimacs.Translation`, `Script` and `Program`
- [x] Properties with StreamData: the clauses read back from the TPTP and SMT-LIB outputs are the input's; the bundled clingo finds as many answer sets as the formula has models, and the least cost of a WCNF as its optimum. z3 5.3.3 answered two CNF and three QDIMACS outputs as expected, by hand, not in the suite; no prover was run on a TPTP output

### Probe (record the findings in OUTLINE §6)

- [x] z3 5.3.3: the tactics that leave propositional clauses of a bit-vector script, and how the goal is printed
- [x] clingo 5.8.2: the ground output to read is aspif (`--mode=gringo --output=intermediate`)
- [x] `swi_elixir`: how a clause crosses the bridge as a term
- [x] `rudof_elixir`: the triples of a graph read with `read_data/3` are its N-Triples serialisation

### `loge_smtlib`

- [x] `Loge.Smtlib.Engines.Tptp`: core with uninterpreted sorts and functions → TF0, well-sortedness checked against the script's declarations. On four scripts z3 5.3.3 on the input and Vampire 5.1.0 on the output agreed (one unsatisfiable, three satisfiable); no property test
- [x] `Loge.Smtlib.Engines.Dimacs`: propositional and bit-vector scripts → DIMACS, z3 bit-blasting. Tested with fake solvers, and against z3 5.3.3 from its release archive (tagged `:z3`, run when on `PATH`)
- [x] `Loge.Smtlib.Translation`, what the two share

### `loge_prolog`, `loge_asp`

- [x] `priv/loge.pl` returns the clauses of a source as terms (`read_clauses/2`), with the built-in goals of each; `Loge.Prolog.Program` reads definite clauses and inlines the sources a directive includes; `Loge.Prolog.Engines.Tptp`, `Asp`. SWI-Prolog on three queries, Vampire 5.1.0 on the TPTP outputs and clingo on the ASP outputs agreed, by hand; no property test
- [x] `Loge.Prolog.Engines.Egglog`: Datalog bottom-up. Decided by use: a query asks for bindings, so it is a relation of its answers, printed after saturation, and then checked, so that a run is `:no` when a query has none. A left-recursive program, on which Prolog does not end, is answered
- [x] `Loge.Asp.Engines.Dimacs`: tight programs by Clark's completion (`Loge.Asp.Completion`) over clingo's ground program (`Loge.Asp.Aspif`); a program that is not tight, a disjunctive head, an aggregate left by grounding and `#minimize` are `:inappropriate`. Property: the models of the output on the atoms are as many as clingo's answer sets

### `loge_turtle`

- [x] `Loge.Turtle.Engines.Tptp`, `Prolog`, `Asp`: a graph as `triple/3` facts over `Loge.Turtle.NTriples` and `Loge.Turtle.Facts`; `:equi_satisfiable`, since a blank node becomes a name. clingo, Vampire 5.1.0 and SWI-Prolog read one graph's outputs, by hand

### Verification and errors

- [x] `loge_verification`: a mix project of tests only. For every translate engine, on generated inputs, the answer of a solver on the input against that of another on the output: clasp, clingo, SWI-Prolog and egglog in every run, z3 and Vampire tagged. It found three faults the unit tests had not: a query of a predicate without clauses raised in the Prolog output of `Loge.Tptp.Engines.Prolog` (now declared `dynamic`), a clause stated twice made the egglog output invalid (now one rule), and the generator's own Prolog needed the same declaration
- [x] Run with Vampire 5.1.0 and z3 5.3.3 on `PATH`: all 19 checks (17 properties, 2 tests) passed at 100 runs per property, in 25 minutes
- [x] 2026-11-20, the z3 properties at 100 runs: "bit-vectors blasted to SAT" found a fault of `Loge.Smtlib.Engines.Dimacs`, which read a `true` or `false` that z3's simplification leaves in a clause (`(not true)`) as a variable; now a literal that holds or fails. Two arithmetic properties added: the round trip SMT-LIB → TF0 → SMT-LIB of integer and real scripts (`Generators.arithmetic/0`) agrees with z3 on the input at 100 runs; Vampire 5.1.0 on the TF0 output refutes satisfiable problems over `$int`, `$real` and `$rat` (`UPSTREAM.md`), so Princess (snapshot-2026-05-20, one static executable) judges the TF0 of integer scripts without `abs` (`Generators.integer_arithmetic/0`), which it decided for 29 of 60 and agreed on each; passed at 100 runs. No judge here reads TPTP real arithmetic soundly: cvc5's release builds have no TPTP reader, Zipperposition 2.1 gives up, Princess times out. The Vampire properties not rerun
- [x] `Loge.run!/3` raises for an input that is a translation without an output, with its status and reasons (`loge`); a name used in two ways is reported on each statement that uses it; Vampire's rejection is `{:rejected, message}` in its words; a z3 output without a goal asks whether the executable is z3
- [ ] Status and differential suites on the TPTP library (OUTLINE §9), and `VERIFICATION.md` per package. The status suite is `loge_verification/test/loge/verification/library_test.exs`: a library problem reaches each engine through translations of `loge_tptp`, sharing its selection (`loge_tptp/test/support`). Run 2026-12-01 at 20 problems, one check at a time, and recorded in `loge_dimacs`, `loge_smtlib`, `loge_asp` and `loge_prolog`: no disagreement in the nine checks that ran. `Prolog.Asp` and `Prolog.Egglog` not run: the run was stopped for low memory. Not checked on the library: `WcnfAsp`, `QdimacsSmtlib` and the Turtle translations, whose inputs no TPTP translation produces. No differential check: SystemB4TPTP has no reference tool for these translations. It found that a translation with a time limit of its own (`Asp.Dimacs`) made the suite raise on `:timeout`; now undecided

### Gate

- [x] `Loge.Registry.translations/0` lists every edge of OUTLINE §8 with the packages loaded: `loge_verification` asserts the registered translate engines are the ones it checks
- [x] No change in `loge` or `kino_loge`
- [x] `notebooks/translations.livemd`: every edge, with the table of the registry, a chain per language and an input outside a fragment; generated from cell attrs with each cell's `to_source/1`, and its 44 engine cells evaluated in order outside Livebook with Vampire 5.1.0 and z3 5.3.3 on `PATH`, each with the expected status. To be checked in Livebook

## Phase 13 — Libraries

Goal: the files a language offers beside the notebook's sources, searched in the cell
and inserted into its editor (OUTLINE §3, §4). Needs phases 5 and 6 only.

### `loge`

- [x] `Loge.Library` (`id`, `label`, `language`, `entries`, `read/2`, `format_error/1`) and `Loge.Library.Entry`; `Loge.Library.search/3`, the one search; the registry's fourth kind (`libraries/0`, `library/1`, `libraries_for/1`, `config :loge, libraries:`); a fake library in `test/support/fakes.ex`, read through by the consumer test

### `loge_tptp`

- [x] `mix loge.tptp.library ROOT` writes `priv/library.tsv` from the headers of a distribution; run on TPTP v10.0.0: 29,467 files, every one described, none other than UTF-8
- [x] `Loge.Tptp.Library` over the index, reading through `Tptp.Resolver.Http`; tptp 0.4.0 required, which fetches under `mix run`, reads every name from seetptp.tptp.org, decodes its numeric references and unpacks a file above 10 MiB. Read from tptp.org by hand, each the distribution's bytes: three nested axiom sets, the 12 files with a `"` in a formula and 21 with one in a comment, and large files from 5 MB to 70 MB
- [x] The 2,101 axiom sets in subdirectories of `Axioms` (`SET007/`, `ITP001/`), in the index since tptp 0.3.4
- [x] A `"` no longer arrives as `&#34;` (tptp 0.3.5); a file cached by 0.3.4 is fetched again
- [x] The 104 files larger than 10 MiB, which seetptp.tptp.org offers only as a `.tgz` (tptp 0.3.6); the four above 260 MB time out after the resolver's 30 s here
- [x] The six files just under 10 MiB that raised `SystemLimitError` in `Tptp.Resolver.Http.contents/1` (tptp 0.4.0): each read in 2 to 3 s, the bytes of v10.0.0

### `kino_loge`

- [x] Both cells: a button per library of the cell's language; a search answered to the client that asked, a click reading the file under `Loge.Run` and inserting it at that client's cursor as an edit; none while a bound input is shown. ExUnit for the events; `library.js` driven in jsdom against a stand-in for the cell; to be checked in Livebook
- [x] `editor()` returns `insert/1`; the bundle rebuilt

### Gate

- [x] `rg -i tptp kino_loge/lib -g '*.ex'` returns nothing
- [ ] In Livebook: search the TPTP library in a Source cell, insert a problem, undo it, and see the insertion in a second browser (to be checked in Livebook)

## Phase 14 — Verdicts carried back

Goal: a run on the output of a translation also states what its verdict says of the
source the chain started from (OUTLINE §8). Needs phases 8 and 12, and comes after the
verification suites of phase 12: a verdict is carried only along relations the record
supports.

Not in this phase: a model or a derivation carried back (the atom table of `Dimacs` is
what a model would need); a function that finds a path in
`Loge.Registry.translations/0`; `loge_mcp`.

### Rules

Every source has a refutation set, the reading of OUTLINE §8: the axioms with the
negated conjecture; a program with the denial of its query; a formula, a script or a
program as it stands where it asks for a model. A verdict is carried as a finding about
that set, a model or none. `preserves` relates the set of the input to that of the
output, so a finding keeps its kind along a step, and a step either carries it or ends
the chain.

| Status of the run on the output                           | Finding  |
| --------------------------------------------------------- | -------- |
| Theorem, ContradictoryAxioms, Unsatisfiable, `:yes`       | no model |
| CounterSatisfiable, Satisfiable, `:no`                    | a model  |
| any other (a timeout, GaveUp, `:success`, `:conformant`)  | none     |

| `preserves`                                 | States                                          | Carries back |
| ------------------------------------------- | ----------------------------------------------- | ------------ |
| `:equivalent`, `:equi_satisfiable`          | the input has a model iff the output has one    | both         |
| `:satisfiability_preserving`, `:theorem`    | if the input has a model, the output has one    | no model     |
| `:unsatisfiability_preserving`              | if the input has none, the output has none      | a model      |

At the start of the chain the finding is named as the source asks: Theorem or
CounterSatisfiable for a problem with a conjecture, Unsatisfiable or Satisfiable for one
without, `:yes` or `:no` for a query. Only the engine that read the source knows which,
so the first step names both statuses. A chain is one refutation set per step: an
outcome used as an include or as a role's value carries nothing.

### Read first (record the findings in OUTLINE §8)

- [ ] `loge`: where `Loge.run!/3` still holds an outcome given as input, before `Loge.Input` reads its output, and where the engine's outcome passes on its way back
- [ ] `Tptp.Szs.Ontology`: the definitions of the five relations, against the second table
- [ ] Every solve engine a translation feeds: the statuses it returns, and that each is the finding of the first table. Satisfiable on a problem with a conjecture says that some model of the axioms is one of the conjecture (Sut08), which decides nothing of the refutation set: no engine may give it there
- [ ] egglog: a run whose checks held is `:success`, so the answer to a Prolog query is carried back from `Loge.Prolog.Engines.Egglog` only when it is `:no`. Decide whether a run with one check that held is `:yes`
- [ ] `Loge.Prolog.Engines.Tptp`, `Asp`, `Egglog` on a program with no query or with several: what the output asks, and so what the step names

### `loge`

- [ ] `Loge.Status.finding/1`: `:model`, `:no_model` or `nil`, the first table
- [ ] `Loge.Status.carries?/2`: a relation and a finding, the second table; a status that is no relation carries neither
- [ ] `Loge.Lineage.Step` (`engine`, `preserves`, `model`, `no_model`): one translation, with the status its input has for either finding of its output
- [ ] `Loge.Outcome.lineage`, a list of steps, the last translation first; `[]` for a run on a source. A translate engine returns its own step; `Loge.run!/3` appends the lineage of an input that is the outcome of a translation, for a translate and a solve engine alike. A `:check` run and a run on the output of a solve engine have `[]`. `c:Loge.Engine.run/2` called directly has the engine's own step only
- [ ] `Loge.Outcome.original/1`: `{:ok, status}`, the status of the first step's input, or `{:stopped, step}` with the step that does not carry the finding, or `:none` for an empty lineage or a status without a finding
- [ ] `Loge.Verdict` describes a carried verdict: the status, and the labels of the engines it came back along
- [ ] Fakes in `test/support/fakes.ex`: a translator per row of the second table; the consumer test carries a verdict along two of them and stops at a third
- [ ] Property (StreamData): along any chain of fake steps, `original/1` is `{:ok, _}` exactly when every step carries the finding

### Language packages

- [ ] The step, built where each package builds its translation outcomes (`Loge.Tptp.Translation`, `Loge.Dimacs.Translation`, `Loge.Smtlib.Translation`, `Loge.Prolog.Program`, `Loge.Asp.Engines.Dimacs`, `Loge.Turtle.Facts`): TPTP with a conjecture names Theorem and CounterSatisfiable, without one Unsatisfiable and Satisfiable; a Prolog program with one query `:yes` and `:no`; DIMACS, ASP, SMT-LIB with one `check-sat` and Turtle Unsatisfiable and Satisfiable
- [ ] WCNF and a script with no or several `check-sat`: the run on the output answers no single question, so its status has no finding; a test for each

### `kino_loge`

- [ ] `KinoLoge.Outcome`: under the verdict of a run with a lineage, the verdict of the original source with the chain's engine labels, or the step at which it stops and the relation that does not carry it; nothing for `[]`. No change to the generated source or to the cells

### `loge_verification`

- [ ] For every translate engine, on generated inputs: `Loge.Outcome.original/1` of a solver's run on the output is the status an independent solver gives the input, or is not `{:ok, _}`; never another status. It takes the place of the suite's own prediction from `preserves`
- [ ] The suite fails for a translate engine whose outcome has no step

### Gate

- [ ] `notebooks/demo.livemd`, the chain of phase 8's gate: the clasp cell shows Theorem for the FOF problem and CounterSatisfiable for the non-theorem, each the status a prover gives the original (to be checked in Livebook)
- [ ] One chain that stops, shown as such: a fake step in `loge`'s tests, as no edge of OUTLINE §8 preserves in one direction only
- [ ] `rg -i tptp kino_loge/lib -g '*.ex'` returns nothing; no generated source changed
- [ ] OUTLINE §3 (`Loge.Outcome`, `Loge.Status`), §8 and §10 state the rules and the lineage; the sentences saying the rules are not written go

## Phase 15 — MCP server

Goal: an agent finds, lints and runs every registered engine, and chains translations by
handle, over the Model Context Protocol 2026-07-28 (OUTLINE §10). Needs phases 5 and 13
only.

### `loge`

- [x] `Loge.run/3`, the non-raising run; `Loge.run!/3` raises what it returns
- [x] `Loge.Run.async/1` gives the work the caller's group leader

### `loge_mcp`

- [x] `Loge.Mcp.handle/2`: `server/discover`, `tools/list`, `tools/call`, `resources/list`, `resources/templates/list`, `resources/read`, `completion/complete`; `_meta` checked on every request; `initialize` answered with `UnsupportedProtocolVersionError`; `resultType` and `serverInfo` on every result
- [x] Tools `catalogue`, `source`, `run`, `search_library`, `read_library`; arguments checked against the input schema (`Loge.Mcp.Schema`); handles in `Loge.Mcp.Handles`; JSON and Markdown of every value (`Loge.Mcp.Json`, `Loge.Mcp.Text`); progress toward `time_limit`
- [x] Resources `loge://handles/{handle}` and `loge://libraries/{library}/{+name}`; completion of library ids and file names
- [x] `Loge.Mcp.Stdio`: a process per request, `notifications/cancelled` ends its run, request work writes to standard error, the logger's default handler moved to standard error when serving on standard output
- [x] Fakes in `test/support`; 70 tests and doctests
- [x] The README's script with path dependencies, on linux aarch64, driven over stdio once `Mix.install/2` had compiled: discover, tools/list, catalogue, clasp, clingo, egglog, swipl, a TPTP lint, ASP → DIMACS → clasp and TPTP → DIMACS → clasp by handle, a non-ASCII source read back through `resources/read`, completion, an unknown engine, an expired handle, a log line after `serve/1` started; every line on standard output a message, exit 0 at end of input
- [x] `loge_mcp.exs` at the root, over the checkout's packages: a forced install (9 s) writes nothing to standard output; an edited path dependency is not recompiled without `MIX_INSTALL_FORCE`
- [x] `loge_mcp.sh` against a stand-in `podman`: the filter `volume=<checkout>:/workspace`, the first container, the server through `exec --interactive`, the message when none runs
- [x] `loge_mcp.sh` in the container, registered with Claude Code 2.1.346 there: connected, 2026-07-28 negotiated, stopped by SIGINT without output
- [ ] `loge_mcp.sh` from the host with podman (not run: no podman in the container)
- [ ] The RDF packages in the script, once rudof_elixir ships bundles beyond linux x86_64 (UPSTREAM.md)
- [x] Release prepared: per-package versions and tags (OUTLINE §2) in every `mix.exs`; `loge` 0.1.2 with `Loge.run/3`; `loge_mcp` 0.1.1 requires it under `LOGE_HEX=1`
- [ ] Published by hand: `loge` 0.1.2, then `loge_mcp` 0.1.1 with `LOGE_HEX=1`; tags `loge-v0.1.2` and `loge_mcp-v0.1.1` pushed

### Gate

- [ ] Claude Code on the host connected through `loge_mcp.sh`, a TPTP problem from the library clausified, run through clasp by handle and its verdict read (not run: needs the user's Claude Code session)
- [x] `rg -i tptp loge_mcp/lib -g '*.ex'` returns nothing
- [x] OUTLINE §1, §2, §3 and §10 describe the package

## Cross-cutting (from day one)

- [ ] `notebooks/<language>.livemd` template per language with a pinned `Mix.install`
- [x] `notebooks/demo.livemd`: guided tour (cell anatomy, settings, TPTP with includes and local Isabelle, one puzzle in ASP/SMT-LIB/Prolog, egglog e-graph, linting, the Elixir API with a CNF built as data); imported with Livebook's own `LiveMarkdown.Import` and every cell evaluated in order (z3 from a scratch download); to be checked in Livebook
- [ ] CI matrix: package × {ubuntu x86_64, ubuntu aarch64, macos}; NIF-bundled engines (clingo, SWI) exercised per OS
- [ ] Clean-machine smoke test before each course
- [x] Shared kill-with-caller in `loge`: `Loge.Executable` for command-line tools, `Loge.Guard` for processes holding a Port (`loge_prolog`, `Loge.Peer`)
- [x] The `:executable` setting in `loge`: `Loge.Executable.setting/1`, `configure/2`, `configured/3`, `verify/1`, `format_error/1`, used by the SMT-LIB and DIMACS engines in place of a copy in each package; settings now in the `:loge` application environment under the engine's module
- [x] Run DIMACS through the `clingo` executable or a `Loge.Peer`, so grounding is cancellable too: the executable, `--mode=clasp` (phase 11)
- [x] Before publishing a package that has a translation: `mix test --only verification`, and its `VERIFICATION.md` for that version with no disagreement (OUTLINE §9); 0.1.1 recorded 2026-12-10, no disagreement
- [x] `Loge.Control.Choice`: a select's choices carry kinds and tags. `SystemOnTptp` offers provers and model finders, each the latest version, with its kinds and SPCs; the Engine cell draws a described select as a filterable list with a dot per kind, a legend beside it and the tags of each entry (to be checked in Livebook)
- [x] The consumer contract of OUTLINE §10 holds: a test in `loge` discovers, configures, lints and runs fake modules through the registry by string ids, and `loge` has no Kino dependency (`loge/test/loge/consumer_test.exs`)

## Open questions

- [x] Smart-cell self-evaluation API in Kino: does not exist (0.19.1)
- [x] SZS vocabulary for non-ATP outcomes: not everything maps; `szs: nil` with a badge for Prolog answers and egglog runs. Superseded by `Loge.Status` (phase 10)
- [x] SZS descriptions for satisfiability problems: they speak of Ax and C, so `Loge.Outcome.problem` is `:satisfiability` for DIMACS, ASP and SMT-LIB and their verdict has no description; one status vocabulary, no per-language labels
- [x] Sessions: dropped (OUTLINE §5)
- [x] Livebook maintainers' stance on smart-cell-only languages: not asked; niche languages are highlighted by the bundled editor instead
- [x] Exact clingo message text at runtime: observed, OUTLINE §6
- [x] setup-beam pair for CI: Elixir 1.20, OTP 29 (`clingo_elixir`'s bundled NIF is built against OTP 29 headers, NIF 2.18)
- [x] Cell types per task (query, solve, validate): no. Two cells by what they produce; the task is the engine's (OUTLINE §4)
- [x] A behaviour of its own for translations: no. A translation is an engine whose outcome carries a source (OUTLINE §3, §8)
- [x] DPLL as an algorithm to show, and a Datalog language: out of scope (OUTLINE §0)
- [x] Where the formula type for translations lives: in `loge_tptp`, as `Loge.Tptp.Formula` (OUTLINE §8)
- [x] How SZS statuses are read is Loge's own decision: Ax of a TPTP problem is its axioms with the negated conjecture; across logics each side has its models in its own logic (OUTLINE §8)
- [x] Loge's own statuses: a status type, `Loge.Status`, holding the ontology's values and Loge's own; every outcome has one (OUTLINE §3, phase 10)
- [x] Rules for carrying a verdict back along a translation: phase 14
- [x] Non-classical TPTP, `Loge.Tptp.Engines.Embed` and the standard translation of modal logic: not planned (2026-12-01)
- [ ] `:equivalent` as a `preserves`: the ontology's Equivalent also says that Ax has a model (Sut08; Equivalent isa Satisfiable on szs.tptp.org), which a translation of an unsatisfiable input cannot claim. Read it without that clause and say so in OUTLINE §8, or name a status of Loge's own. Phase 14 does not depend on the answer: it uses only that models exist on both sides or on neither
- [ ] Equality in `Dimacs`: rejected as `:inappropriate`; adding the ground instances of the equality axioms is open. `Ground` keeps equations
- [x] Description logics: out of scope until an Elixir binding of a DL reasoner exists (davfuenmayor); its syntax is then the binding's
- [x] ShEx shape map: the source of the ShEx engine and a language of `loge_shex`; schema and data are its roles (OUTLINE §3)
- [x] Semantic web packages: one per language, `loge_turtle`, `loge_sparql`, `loge_shex`; SHACL is an engine of `loge_turtle`, and `loge_shex` holds ShExC with its shape maps
- [x] SPARQL on an endpoint: an engine of its own with an `endpoint` control, no role
