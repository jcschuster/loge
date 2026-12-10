defmodule Loge.Egglog.DiagnosticsTest do
  use ExUnit.Case, async: true

  alias Loge.{Diagnostic, Range}
  alias Loge.Egglog.Diagnostics

  test "each place is ranged in the source and carries the message without the quotes" do
    source = "(let x 1)\n(let x\n  2)"

    message =
      "In 1:1-9: (let x 1)\nIn 2:1-3:4: (let x\n  2)\nShadowing is not allowed, but found x"

    places = [
      %{file: nil, start_byte: 0, end_byte: 9},
      %{file: nil, start_byte: 10, end_byte: 21}
    ]

    assert Diagnostics.new(source, "shadowing", message, places) == [
             Diagnostic.new(
               "shadowing",
               :error,
               Range.new(1, column: 1, end_line: 1, end_column: 10),
               "Shadowing is not allowed, but found x"
             ),
             Diagnostic.new(
               "shadowing",
               :error,
               Range.new(2, column: 1, end_line: 3, end_column: 5),
               "Shadowing is not allowed, but found x"
             )
           ]
  end

  test "a place in an included file is on line 1 and names the file" do
    message = "In 2:8-13 of defs: (Nm 1)\nUnbound function Nm"

    assert Diagnostics.new("(include \"defs\")", "type_error", message, [
             %{file: "defs", start_byte: 30, end_byte: 36}
           ]) == [
             Diagnostic.new("type_error", :error, Range.new(1), "in 'defs': Unbound function Nm")
           ]
  end
end
