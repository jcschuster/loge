defmodule Loge.Mcp.ToolsTest do
  use ExUnit.Case, async: false

  import Loge.Mcp.Messages

  describe "catalogue" do
    test "lists every language and the engines that read it" do
      catalogue = tool("catalogue", %{})

      assert [
               %{"id" => "fake", "label" => "Fake", "extensions" => [".fk"]} = fake,
               %{"id" => "fake_target", "libraries" => []}
             ] = catalogue["languages"]

      assert fake["libraries"] == [%{"id" => "fake_library", "label" => "Fake library"}]

      assert Enum.map(catalogue["engines"], & &1["id"]) ==
               ["fake_translator", "fake_solver", "fake_validator"]
    end

    test "describes an engine's task, roles and controls" do
      [translator, solver, validator] = tool("catalogue", %{})["engines"]

      assert %{
               "task" => "translate",
               "languages" => ["fake"],
               "to" => "fake_target",
               "preserves" => "equi_satisfiable"
             } = translator

      assert %{"task" => "solve", "roles" => []} = solver

      assert [
               %{"key" => "time_limit", "type" => "integer", "default" => 5},
               %{"key" => "mode", "type" => "select", "default" => "fast", "choices" => choices},
               %{"key" => "proof", "type" => "boolean", "default" => false},
               %{"key" => "hint", "type" => "text", "choices" => [%{"value" => "none"}]}
             ] = solver["controls"]

      assert choices == [
               %{"value" => "fast", "kinds" => ["quick"], "tags" => ["F"]},
               %{"value" => "slow", "kinds" => [], "tags" => []}
             ]

      assert %{"task" => "check", "roles" => [role]} = validator

      assert role == %{
               "key" => "data",
               "label" => "Data",
               "languages" => ["fake_target"],
               "required" => true
             }
    end

    test "with a language, only that language and its engines" do
      catalogue = tool("catalogue", %{"language" => "fake_target"})

      assert [%{"id" => "fake_target"}] = catalogue["languages"]
      assert [%{"id" => "fake_solver"}] = catalogue["engines"]
    end

    test "an unknown language is a tool error naming the languages" do
      assert tool_error("catalogue", %{"language" => "klingon"}) =~ "fake, fake_target"
    end

    test "the text is the catalogue as JSON" do
      %{"content" => [%{"type" => "text", "text" => text}], "structuredContent" => structured} =
        result(call("catalogue", %{}))

      assert JSON.decode!(text) == structured
    end
  end

  describe "source" do
    test "keeps a source under a handle and lints it" do
      assert %{"handle" => handle, "language" => "fake", "diagnostics" => [diagnostic]} =
               tool("source", %{"language" => "fake", "text" => "bad."})

      assert is_binary(handle) and byte_size(handle) >= 20

      assert diagnostic == %{
               "code" => "FAKE0001",
               "severity" => "warning",
               "range" => %{"line" => 1, "column" => 1, "end_line" => nil, "end_column" => 4},
               "message" => "bad",
               "hint" => nil,
               "related" => []
             }
    end

    test "says in its text what the handle is and what the lint found" do
      %{"content" => [%{"type" => "text", "text" => text}, link]} =
        result(call("source", %{"language" => "fake", "text" => "bad."}))

      assert text =~ "Handle: "
      assert text =~ "- warning at 1:1: bad (FAKE0001)"
      assert %{"type" => "resource_link", "uri" => "loge://handles/" <> _handle} = link
    end

    test "lints with its includes, given as text or by handle" do
      %{"handle" => defs} = tool("source", %{"language" => "fake", "text" => "d."})

      assert %{"diagnostics" => []} =
               tool("source", %{
                 "language" => "fake",
                 "text" => "include(a). include(b).",
                 "includes" => %{"a" => "a.", "b" => %{"handle" => defs}}
               })

      assert %{"diagnostics" => [%{"message" => "b is not included"}]} =
               tool("source", %{"language" => "fake", "text" => "include(b)."})
    end

    test "refuses an unknown language and an unknown handle" do
      assert tool_error("source", %{"language" => "klingon", "text" => ""}) =~ "klingon"

      assert tool_error("source", %{
               "language" => "fake",
               "text" => "",
               "includes" => %{"a" => %{"handle" => "gone"}}
             }) =~ "no handle \"gone\""
    end

    test "refuses arguments it does not take" do
      assert tool_error("source", %{"language" => "fake"}) =~ "text"

      assert tool_error("source", %{"language" => "fake", "text" => "", "bind" => "x"}) =~
               "bind"
    end
  end

  describe "run" do
    test "runs an engine on text and keeps the outcome under a handle" do
      outcome = tool("run", %{"engine" => "fake_translator", "input" => "p."})

      assert %{
               "handle" => handle,
               "engine" => "fake_translator",
               "problem" => "translation",
               "output" => %{"language" => "fake_target", "text" => "P."},
               "raw" => "translated",
               "views" => []
             } = outcome

      assert %{
               "id" => "equi_satisfiable",
               "name" => "EquiSatisfiable",
               "legend" => "Ax: the input, C: the output",
               "success" => true,
               "tone" => "positive"
             } = outcome["status"]

      assert is_binary(handle)
    end

    test "chains runs by handle: an outcome is its output" do
      %{"handle" => translated} = tool("run", %{"engine" => "fake_translator", "input" => "p."})

      assert %{"raw" => "s SATISFIABLE\nP.", "status" => %{"id" => "satisfiable"}} =
               tool("run", %{"engine" => "fake_solver", "input" => %{"handle" => translated}})
    end

    test "runs on a kept source with the includes it carries" do
      %{"handle" => defs} = tool("source", %{"language" => "fake", "text" => "d."})

      %{"handle" => problem} =
        tool("source", %{
          "language" => "fake",
          "text" => "include(defs).",
          "includes" => %{"defs" => %{"handle" => defs}}
        })

      assert %{"output" => %{"text" => "INCLUDE(DEFS).\nd."}} =
               tool("run", %{"engine" => "fake_translator", "input" => %{"handle" => problem}})
    end

    test "reads the options as the engine's controls" do
      %{"handle" => handle} =
        tool("run", %{
          "engine" => "fake_solver",
          "input" => "p.",
          "options" => %{"mode" => "slow", "time_limit" => "9", "proof" => true}
        })

      assert {:ok, %Loge.Outcome{details: %{options: options}}} = Loge.Mcp.Handles.fetch(handle)
      assert Enum.sort(options) == [mode: :slow, proof: true, time_limit: 9]
    end

    test "refuses an option that is no control, and a setting above all" do
      for options <- [%{"limit" => 1}, %{"executable" => "/bin/sh"}] do
        assert tool_error("run", %{
                 "engine" => "fake_solver",
                 "input" => "p.",
                 "options" => options
               }) =~ "time_limit, mode, proof, hint"
      end
    end

    test "refuses a value outside a control's choices, naming them" do
      assert tool_error("run", %{
               "engine" => "fake_solver",
               "input" => "p.",
               "options" => %{"mode" => "medium"}
             }) =~ "fast, slow"
    end

    test "gives the engine its roles" do
      assert %{"raw" => "p. against d", "status" => %{"id" => "conformant"}} =
               tool("run", %{
                 "engine" => "fake_validator",
                 "input" => "p.",
                 "roles" => %{"data" => "d"}
               })

      assert tool_error("run", %{
               "engine" => "fake_validator",
               "input" => "p.",
               "roles" => %{"shapes" => "s"}
             }) =~ "data"

      assert tool_error("run", %{"engine" => "fake_validator", "input" => "p."}) =~
               "needs the role :data"
    end

    test "reports a misuse Loge refuses as a tool error" do
      %{"handle" => source} = tool("source", %{"language" => "fake", "text" => "p."})

      assert tool_error("run", %{"engine" => "fake_solver", "input" => %{"handle" => source}}) =~
               "reads [:fake_target], not :fake"
    end

    test "a translation outside its fragment has no output, and stops the next run" do
      outside = tool("run", %{"engine" => "fake_translator", "input" => "outside"})

      assert %{"status" => %{"id" => "inappropriate"}, "output" => nil} = outside

      assert [%{"type" => "diagnostics", "diagnostics" => [%{"message" => "outside"}]}] =
               outside["views"]

      assert tool_error("run", %{
               "engine" => "fake_solver",
               "input" => %{"handle" => outside["handle"]}
             }) =~ "gave no output"
    end

    @tag :capture_log
    test "reports the engine's failure and its crash as tool errors" do
      assert tool_error("run", %{"engine" => "fake_solver", "input" => "FAIL"}) ==
               "the solver refused"

      assert tool_error("run", %{"engine" => "fake_solver", "input" => "CRASH"}) =~
               "crashed"
    end

    test "encodes every view" do
      %{"views" => views} = tool("run", %{"engine" => "fake_solver", "input" => "p."})

      assert views == [
               %{"type" => "badge", "label" => "optimum found", "tone" => "positive"},
               %{"type" => "models", "models" => [[1, -2]]},
               %{
                 "type" => "titled",
                 "title" => "Answers",
                 "view" => %{
                   "type" => "table",
                   "columns" => ["X", "Y"],
                   "rows" => [["a", nil], ["b", 2]]
                 }
               },
               %{"type" => "text", "text" => "p.", "language" => "fake"},
               %{"type" => "graph", "mermaid" => "flowchart LR\n  a --> b"},
               %{
                 "type" => "diagnostics",
                 "diagnostics" => [
                   %{
                     "code" => "W1",
                     "severity" => "info",
                     "range" => %{
                       "line" => 2,
                       "column" => nil,
                       "end_line" => nil,
                       "end_column" => nil
                     },
                     "message" => "note",
                     "hint" => "h",
                     "related" => []
                   }
                 ]
               }
             ]
    end

    test "renders the outcome as text, the output in a fence of its language" do
      %{"content" => [%{"type" => "text", "text" => text}, link]} =
        result(call("run", %{"engine" => "fake_translator", "input" => "p."}))

      assert text =~ "EquiSatisfiable (ESA)"
      assert text =~ "Ax: the input, C: the output"
      assert text =~ "Output in Fake target:\n```\nP.\n```"
      assert %{"type" => "resource_link", "uri" => "loge://handles/" <> _} = link
    end

    test "renders the raw output of an outcome without output" do
      %{"content" => [%{"text" => text} | _]} =
        result(call("run", %{"engine" => "fake_solver", "input" => "p."}))

      assert text =~ "Satisfiable (SAT)"
      assert text =~ "optimum found"
      assert text =~ "| X | Y |"
      assert text =~ "```fake\np.\n```"
      assert text =~ "```mermaid\nflowchart LR"
      assert text =~ "Raw output:\n```\ns SATISFIABLE\np.\n```"
    end

    test "reports progress while the engine runs, toward its time limit" do
      message =
        call("run", %{
          "engine" => "fake_solver",
          "input" => "WAIT",
          "options" => %{"time_limit" => 9}
        })
        |> put_in(["params", "_meta", "progressToken"], "p1")

      test = self()
      request = Task.async(fn -> Loge.Mcp.handle(message, &send(test, {:notified, &1})) end)

      assert_receive {:notified, %{"method" => "notifications/progress", "params" => params}},
                     3_000

      assert %{"progressToken" => "p1", "progress" => 1, "total" => 9} = params
      assert params["message"] =~ "Fake solver"

      finish(request)
    end

    test "sends no progress without a progress token" do
      request =
        Task.async(fn -> handle(call("run", %{"engine" => "fake_solver", "input" => "WAIT"})) end)

      refute_receive {:notified, _notification}, 1_500
      finish(request)
    end

    test "the death of the request ends the run" do
      request =
        Task.async(fn -> handle(call("run", %{"engine" => "fake_solver", "input" => "WAIT"})) end)

      engine = await_registered(Loge.Mcp.Fake.Waiting)
      monitor = Process.monitor(engine)
      Task.shutdown(request, :brutal_kill)

      assert_receive {:DOWN, ^monitor, :process, ^engine, _reason}
    end
  end

  describe "search_library" do
    test "lists the entries holding every word of the query" do
      assert %{"entries" => [%{"name" => "Problems/A+1.p", "description" => "Alpha and Beta"}]} =
               tool("search_library", %{"library" => "fake_library", "query" => "alpha beta"})

      assert %{"entries" => [_one]} =
               tool("search_library", %{
                 "library" => "fake_library",
                 "query" => "",
                 "limit" => 1
               })
    end

    test "refuses an unknown library" do
      assert tool_error("search_library", %{"library" => "none", "query" => ""}) =~
               "fake_library"
    end
  end

  describe "read_library" do
    test "keeps a file as a source and gives its text" do
      assert %{"handle" => handle, "language" => "fake", "text" => "from(Problems/A+1.p)."} =
               tool("read_library", %{"library" => "fake_library", "name" => "Problems/A+1.p"})

      assert {:ok, %Loge.Source{language: :fake, text: "from(Problems/A+1.p)."}} =
               Loge.Mcp.Handles.fetch(handle)
    end

    test "refuses a name the index does not hold" do
      assert tool_error("read_library", %{"library" => "fake_library", "name" => "../x"}) =~
               "Fake library has no file \"../x\""
    end

    test "reports why a file cannot be read" do
      assert tool_error("read_library", %{"library" => "fake_library", "name" => "Axioms/C+0.ax"}) ==
               "the file is gone"
    end
  end

  defp finish(request) do
    engine = await_registered(Loge.Mcp.Fake.Waiting)
    monitor = Process.monitor(engine)
    Task.shutdown(request, :brutal_kill)
    assert_receive {:DOWN, ^monitor, :process, ^engine, _reason}
  end

  defp await_registered(name) do
    case Process.whereis(name) do
      nil ->
        Process.sleep(10)
        await_registered(name)

      pid ->
        pid
    end
  end
end
