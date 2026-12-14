defmodule Loge.Mcp.Fake.Language do
  @moduledoc false
  @behaviour Loge.Language

  alias Loge.{Analysis, Diagnostic, Range}

  @impl true
  def id, do: :fake
  @impl true
  def label, do: "Fake"
  @impl true
  def extensions, do: [".fk"]
  @impl true
  def editor_language, do: "fake"

  @impl true
  def include_names(source),
    do: for([_, name] <- Regex.scan(~r/include\((\w+)\)/, source), do: name)

  @impl true
  def analyze(source, options) do
    includes = Keyword.get(options, :includes, %{})

    missing =
      for name <- include_names(source), not Map.has_key?(includes, name) do
        Diagnostic.new("FAKE0002", :error, Range.new(1), "#{name} is not included")
      end

    bad =
      if String.contains?(source, "bad"),
        do: [Diagnostic.new("FAKE0001", :warning, Range.new(1, column: 1, end_column: 4), "bad")],
        else: []

    %Analysis{language: :fake, source: source, diagnostics: bad ++ missing}
  end
end

defmodule Loge.Mcp.Fake.Target do
  @moduledoc false
  @behaviour Loge.Language

  @impl true
  def id, do: :fake_target
  @impl true
  def label, do: "Fake target"
  @impl true
  def extensions, do: [".ft"]
  @impl true
  def editor_language, do: nil
  @impl true
  def include_names(_source), do: []
  @impl true
  def analyze(source, _options),
    do: %Loge.Analysis{language: :fake_target, source: source, diagnostics: []}
end

defmodule Loge.Mcp.Fake.Translator do
  @moduledoc false
  @behaviour Loge.Engine

  alias Loge.{Diagnostic, Outcome, Range}

  @impl true
  def id, do: :fake_translator
  @impl true
  def label, do: "Fake translator"
  @impl true
  def languages, do: [:fake]
  @impl true
  def task, do: {:translate, :fake_target, :equi_satisfiable}
  @impl true
  def config_schema, do: []
  @impl true
  def configure(_settings), do: :ok
  @impl true
  def verify(_settings), do: :ok
  @impl true
  def roles, do: []
  @impl true
  def controls, do: []

  @impl true
  def run(input, options) do
    included =
      Loge.Source.closure(input, Keyword.get(options, :includes, %{}))
      |> Enum.sort()
      |> Enum.map(fn {_name, source} -> text(source) end)

    case text(input) do
      "outside" <> _rest ->
        {:ok,
         %Outcome{
           status: :inappropriate,
           problem: :translation,
           raw: "",
           engine: id(),
           views: [
             {:diagnostics, [Diagnostic.new("FRAGMENT", :error, Range.new(1), "outside")]}
           ]
         }}

      text ->
        {:ok,
         %Outcome{
           status: :equi_satisfiable,
           problem: :translation,
           raw: "translated",
           engine: id(),
           output: Loge.source(:fake_target, Enum.join([String.upcase(text) | included], "\n"))
         }}
    end
  end

  @impl true
  def format_error(reason), do: inspect(reason)

  defp text(input), do: IO.iodata_to_binary(Loge.Input.to_iodata(input))
end

defmodule Loge.Mcp.Fake.Solver do
  @moduledoc false
  @behaviour Loge.Engine

  alias Loge.{Config.Field, Control, Diagnostic, Outcome, Range}

  @impl true
  def id, do: :fake_solver
  @impl true
  def label, do: "Fake solver"
  @impl true
  def languages, do: [:fake_target]
  @impl true
  def task, do: :solve

  @impl true
  def config_schema,
    do: [%Field{key: :executable, type: :string, required?: false, group: :connection}]

  @impl true
  def configure(_settings), do: :ok
  @impl true
  def verify(_settings), do: :ok
  @impl true
  def roles, do: []

  @impl true
  def controls do
    [
      %Control{key: :time_limit, type: :integer, label: "Time limit (s)", default: 5},
      %Control{
        key: :mode,
        type: :select,
        label: "Mode",
        choices: [%Control.Choice{value: :fast, kinds: ["quick"], tags: ["F"]}, :slow],
        default: :fast
      },
      %Control{key: :proof, type: :boolean, label: "Proof", default: false},
      %Control{key: :hint, type: :text, label: "Hint", choices: ["none"]}
    ]
  end

  @impl true
  def run(input, options) do
    case IO.iodata_to_binary(Loge.Input.to_iodata(input)) do
      "WAIT" <> _rest ->
        Process.register(self(), Loge.Mcp.Fake.Waiting)
        Process.sleep(:infinity)

      "CRASH" <> _rest ->
        raise "crashed"

      "FAIL" <> _rest ->
        {:error, :refused}

      "PRINT" <> _rest ->
        IO.puts("printed")
        run("p.", options)

      text ->
        {:ok,
         %Outcome{
           status: :satisfiable,
           problem: :satisfiability,
           raw: "s SATISFIABLE\n" <> text,
           engine: id(),
           views: [
             {:badge, "optimum found", :positive},
             {:models, [[1, -2]]},
             {:titled, "Answers", {:table, ["X", "Y"], [["a", nil], [:b, 2]]}},
             {:text, "p.", "fake"},
             {:graph, "flowchart LR\n  a --> b"},
             {:diagnostics, [Diagnostic.new("W1", :info, Range.new(2), "note", hint: "h")]}
           ],
           details: %{options: options}
         }}
    end
  end

  @impl true
  def format_error(:refused), do: "the solver refused"
end

defmodule Loge.Mcp.Fake.Validator do
  @moduledoc false
  @behaviour Loge.Engine

  alias Loge.Role

  @impl true
  def id, do: :fake_validator
  @impl true
  def label, do: "Fake validator"
  @impl true
  def languages, do: [:fake]
  @impl true
  def task, do: :check
  @impl true
  def config_schema, do: []
  @impl true
  def configure(_settings), do: :ok
  @impl true
  def verify(_settings), do: :ok

  @impl true
  def roles, do: [%Role{key: :data, label: "Data", languages: [:fake_target], required?: true}]

  @impl true
  def controls, do: []

  @impl true
  def run(input, options) do
    data = IO.iodata_to_binary(Loge.Input.to_iodata(Keyword.fetch!(options, :data)))

    {:ok,
     %Loge.Outcome{
       status: :conformant,
       problem: :verification,
       raw: IO.iodata_to_binary(Loge.Input.to_iodata(input)) <> " against " <> data,
       engine: id()
     }}
  end

  @impl true
  def format_error(reason), do: inspect(reason)
end

defmodule Loge.Mcp.Fake.Library do
  @moduledoc false
  @behaviour Loge.Library

  alias Loge.Library.Entry

  @impl true
  def id, do: :fake_library
  @impl true
  def label, do: "Fake library"
  @impl true
  def language, do: :fake

  @impl true
  def entries do
    [
      %Entry{name: "Problems/A+1.p", description: "Alpha and Beta"},
      %Entry{name: "Problems/B+1.p", description: "beta"},
      %Entry{name: "Axioms/C+0.ax", description: ""}
    ]
  end

  @impl true
  def read("Axioms/C+0.ax", _options), do: {:error, :gone}
  def read(name, _options), do: {:ok, "from(#{name})."}

  @impl true
  def format_error(:gone), do: "the file is gone"
end
