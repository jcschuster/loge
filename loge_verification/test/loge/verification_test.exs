defmodule Loge.VerificationTest do
  use ExUnit.Case, async: true

  alias Loge.Outcome

  describe "answer/1" do
    for {status, answer} <- [
          satisfiable: :satisfiable,
          counter_satisfiable: :satisfiable,
          no: :satisfiable,
          unsatisfiable: :unsatisfiable,
          theorem: :unsatisfiable,
          contradictory_axioms: :unsatisfiable,
          yes: :unsatisfiable,
          timeout: :undecided
        ] do
      test "#{status} is #{answer}" do
        outcome = %Outcome{status: unquote(status), raw: "", engine: :vampire}
        assert Loge.Verification.answer(outcome) == unquote(answer)
      end
    end

    test "egglog's success is unsatisfiable" do
      assert Loge.Verification.answer(%Outcome{status: :success, raw: "", engine: :egglog}) ==
               :unsatisfiable
    end
  end
end
