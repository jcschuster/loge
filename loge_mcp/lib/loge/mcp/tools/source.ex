defmodule Loge.Mcp.Tools.Source do
  @moduledoc """
  The `source` tool: keeps source text in a language, with the sources its includes
  name, under a handle, and lints it (`Loge.lint/3`). The handle is the source a
  notebook binds to a variable: the input of a run, a role's value or an include.
  """

  @behaviour Loge.Mcp.Tool

  alias Loge.Mcp.{Handles, Json, Text, Tool}

  @impl true
  def definition do
    %{
      "name" => "source",
      "title" => "Keep and lint a source",
      "description" => """
      Keeps a source under a handle and lints it: the diagnostics name line, column, \
      severity and code. Pass the handle to `run`, or as an include of another \
      source, instead of the text.\
      """,
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "language" => %{
            "type" => "string",
            "enum" => Enum.map(Loge.Registry.languages(), &Atom.to_string(&1.id())),
            "description" => "The language of the text."
          },
          "text" => %{"type" => "string", "description" => "The source text."},
          "includes" => %{
            "type" => "object",
            "description" =>
              "The sources the text includes, by the name its includes use, as text or by handle.",
            "additionalProperties" => Tool.source_schema("An included source.")
          }
        },
        "required" => ["language", "text"],
        "additionalProperties" => false
      },
      "annotations" => %{
        "readOnlyHint" => false,
        "destructiveHint" => false,
        "idempotentHint" => false,
        "openWorldHint" => false
      }
    }
  end

  @impl true
  def call(%{"language" => id, "text" => text} = arguments, _progress) do
    {:ok, language} = Loge.Registry.language(id)

    with {:ok, includes} <- Tool.sources(Map.get(arguments, "includes", %{})),
         diagnostics when is_list(diagnostics) <-
           Tool.supervised(fn -> Loge.lint(language, text, includes: includes) end, fn _ ->
             :ok
           end) do
      handle = Handles.keep(Loge.source(language.id(), text, includes: includes))

      {:ok, [Tool.text(Text.source(handle, diagnostics)), Tool.link(handle)],
       %{
         "handle" => handle,
         "language" => id,
         "diagnostics" => Enum.map(diagnostics, &Json.diagnostic/1)
       }}
    end
  end
end
