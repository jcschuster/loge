defmodule Loge.Verification.LibraryTest do
  use ExUnit.Case, async: true

  import Loge.Tptp.Verification

  alias Loge.Asp.Engines, as: Asp
  alias Loge.Dimacs.Engines, as: Dimacs
  alias Loge.Prolog.Engines, as: Prolog
  alias Loge.Smtlib.Engines, as: Smtlib
  alias Loge.Tptp.Engines, as: Tptp

  @moduletag :verification
  @moduletag :status
  @moduletag timeout: :infinity

  setup_all do
    %{root: library!()}
  end

  describe "status: the recorded status of a problem predicts the answer on the output" do
    for {name, forms, engines, judge} <- [
          {"Dimacs.Tptp under Vampire", ["-"], [Tptp.Ground, Tptp.Dimacs, Dimacs.Tptp],
           &vampire/1},
          {"Dimacs.Smtlib under z3", ["-"], [Tptp.Ground, Tptp.Dimacs, Dimacs.Smtlib],
           &z3_smtlib/1},
          {"Dimacs.Asp under clingo", ["-"], [Tptp.Ground, Tptp.Dimacs, Dimacs.Asp],
           &Loge.Verification.clingo/1},
          {"Smtlib.Tptp under Vampire", ["+", "-"], [Tptp.Smtlib, Smtlib.Tptp], &vampire/1},
          {"Smtlib.Tptp under Princess", ["_"], [Tptp.Smtlib, Smtlib.Tptp],
           &Loge.Verification.princess/1},
          {"Smtlib.Dimacs under z3", ["-"],
           [Tptp.Ground, Tptp.Dimacs, Dimacs.Smtlib, Smtlib.Dimacs], &z3_dimacs/1},
          {"Asp.Dimacs on choices under z3", ["-"],
           [Tptp.Ground, Tptp.Dimacs, Dimacs.Asp, Asp.Dimacs], &z3_dimacs/1},
          {"Asp.Dimacs on Horn clauses under z3", ["-"], [Tptp.Prolog, Prolog.Asp, Asp.Dimacs],
           &z3_dimacs/1},
          {"Prolog.Tptp under Vampire", ["-"], [Tptp.Prolog, Prolog.Tptp], &vampire/1},
          {"Prolog.Asp under clingo", ["-"], [Tptp.Prolog, Prolog.Asp],
           &Loge.Verification.clingo/1},
          {"Prolog.Egglog under egglog", ["-"], [Tptp.Prolog, Prolog.Egglog],
           &Loge.Verification.egglog/1}
        ] do
      test name, %{root: root} do
        judge = unquote(Macro.escape(judge))

        tally =
          check(
            problems(root, unquote(forms)),
            unquote(engines),
            &verdict(judge.(&2), &1.expected),
            root
          )

        report(unquote(name), tally)
        assert tally.disagree == []
      end
    end
  end
end
