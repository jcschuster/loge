defmodule Loge.Mcp.Tools.Catalogue do
  @moduledoc """
  The `catalogue` tool: the registered languages, each with its libraries, and the
  engines, each with its task, the languages it reads, its roles and its controls
  (`Loge.Mcp.Json.language/1`, `Loge.Mcp.Json.engine/1`). With `language`, that
  language and the engines that read it.
  """

  @behaviour Loge.Mcp.Tool

  alias Loge.Mcp.{Json, Tool}

  @impl true
  def definition do
    %{
      "name" => "catalogue",
      "title" => "Languages and engines",
      "description" => """
      The languages Loge reads and the engines that run on each. An engine's task is \
      solve, check or translate; a translation names the language it writes and the \
      relation it preserves. Its controls are the options `run` takes, with their \
      types, defaults and choices; its roles are further sources it reads beside the \
      input, such as a schema to validate against.\
      """,
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "language" => %{
            "type" => "string",
            "enum" => Enum.map(Loge.Registry.languages(), &Atom.to_string(&1.id())),
            "description" => "Only this language and the engines that read it."
          }
        },
        "additionalProperties" => false
      },
      "annotations" => %{"readOnlyHint" => true, "openWorldHint" => false}
    }
  end

  @impl true
  def call(%{"language" => id}, _progress) do
    {:ok, language} = Loge.Registry.language(id)
    catalogue([language], Loge.Registry.engines_for(language.id()))
  end

  def call(%{}, _progress), do: catalogue(Loge.Registry.languages(), Loge.Registry.engines())

  defp catalogue(languages, engines) do
    Tool.json(%{
      "languages" => Enum.map(languages, &Json.language/1),
      "engines" => Enum.map(engines, &Json.engine/1)
    })
  end
end
