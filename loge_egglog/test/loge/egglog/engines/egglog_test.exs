defmodule Loge.Egglog.Engines.EgglogTest do
  use ExUnit.Case, async: true

  alias Loge.{Control, Diagnostic, Outcome, Range}
  alias Loge.Egglog.Engines.Egglog

  @math """
  (datatype Math (Num i64) (Add Math Math) (Mul Math Math))
  (rewrite (Add a b) (Add b a))
  (rewrite (Mul a (Num 1)) a)
  (let e (Add (Mul (Num 2) (Num 1)) (Num 3)))
  (run 5)
  """

  test "describes the engine" do
    assert Egglog.id() == :egglog
    assert Egglog.languages() == [:egglog]
    assert Egglog.roles() == []
    assert Egglog.config_schema() == []
    assert Egglog.verify([]) == :ok
    assert [%Control{key: :graph, type: :boolean, default: false}] = Egglog.controls()
  end

  test "a program that runs to its end is a success and shows its outputs" do
    assert {:ok, %Outcome{status: :success, engine: :egglog, views: [text], raw: raw}} =
             Egglog.run(@math <> "(check (= e (Add (Num 3) (Num 2))))\n(extract e)", [])

    assert raw in ["(Add (Num 3) (Num 2))\n", "(Add (Num 2) (Num 3))\n"]
    assert text == {:text, raw, nil}
  end

  test "a failed check stops the program with no, and shows egglog's message" do
    assert {:ok, %Outcome{status: :no, views: [], raw: raw}} =
             Egglog.run(@math <> "(check (= e (Num 5)))", [])

    assert raw =~ "Check failed"
  end

  test "the e-graph as a Mermaid flowchart" do
    assert {:ok, %Outcome{views: [{:graph, mermaid}]}} = Egglog.run(@math, graph: true)
    assert mermaid =~ ~r/^flowchart TB$/m
  end

  test "the includes of the run and those the source carries are run with it" do
    defs = Loge.source(:egglog, "(datatype M (Num i64))")

    program =
      Loge.source(:egglog, "(include \"defs\")\n(let x (Num 1))\n(extract x)",
        includes: %{"defs" => defs}
      )

    assert {:ok, %Outcome{status: :success, raw: "(Num 1)\n"}} = Egglog.run(program, [])

    assert {:ok, %Outcome{raw: "(Num 1)\n"}} =
             Egglog.run("(include \"defs\")\n(let x (Num 1))\n(extract x)",
               includes: %{"defs" => defs}
             )
  end

  test "a type error is an invalid program, placed where egglog places it" do
    assert {:error, {:invalid_program, [diagnostic]} = reason} =
             Egglog.run("(datatype M (Num i64))\n(let x (Num \"s\"))", [])

    message = ~s(Expect expression "s" to have type i64, but get type String)

    assert diagnostic ==
             Diagnostic.new(
               "type_error",
               :error,
               Range.new(2, column: 13, end_line: 2, end_column: 16),
               message
             )

    assert Egglog.format_error(reason) == "Invalid egglog program:\nline 2: " <> message
  end

  test "a place spanning lines leaves egglog's message without its quote" do
    assert {:error, {:invalid_program, [diagnostic]}} =
             Egglog.run("(datatype M (Num i64))\n(let x (Nm\n  1))", [])

    assert %Diagnostic{code: "type_error", message: "Unbound function Nm"} = diagnostic
    assert %Range{line: 2, column: 8, end_line: 3} = diagnostic.range
  end

  test "an error at two places is a diagnostic at each" do
    assert {:error, {:invalid_program, [first, second]}} = Egglog.run("(let x 1)\n(let x 2)", [])

    assert [first.range.line, second.range.line] == [1, 2]

    assert Enum.uniq([{first.code, first.message}, {second.code, second.message}]) ==
             [{"shadowing", "Shadowing is not allowed, but found x"}]
  end

  test "an include no source of that name holds is an invalid program" do
    assert {:error, {:invalid_program, [%Diagnostic{code: "io_error"} = diagnostic]}} =
             Egglog.run("(include \"defs\")", [])

    assert diagnostic.message =~ "No such file"
  end

  test "an error inside an include is placed on line 1 and names the include" do
    for {defs, code, message} <- [
          {"(datatype M (Num i64))\n(let y (Nm 1))", "type_error",
           "in 'defs': Unbound function Nm"},
          {"(datatype M", "parse_error", "in 'defs': parse error: unexpected end of file"}
        ] do
      assert {:error, {:invalid_program, [diagnostic]}} =
               Egglog.run("(include \"defs\")",
                 includes: %{"defs" => Loge.source(:egglog, defs)}
               )

      assert diagnostic == Diagnostic.new(code, :error, Range.new(1), message)
    end
  end

  test "a program that does not parse is an error carrying its diagnostics" do
    assert {:error, {:invalid_program, [%Diagnostic{code: "parse_error"}]} = reason} =
             Egglog.run(Loge.source(:egglog, "(datatype M"), [])

    assert Egglog.format_error(reason) =~ ~r/^Invalid egglog program:\nline 1: parse error/
  end

  test "Loge.run!/3 runs the engine" do
    assert %Outcome{status: :success, views: []} = Loge.run!(Egglog, @math, graph: false)
  end
end
