defmodule Loge.Mcp.Tools.SearchLibrary do
  @moduledoc """
  The `search_library` tool: the files of a `Loge.Library` whose name or description
  holds every word of a query, by `Loge.Library.search/3`.
  """

  @behaviour Loge.Mcp.Tool

  alias Loge.Mcp.Tool

  @impl true
  def definition do
    %{
      "name" => "search_library",
      "title" => "Search a library",
      "description" => """
      Searches a library of problems and axiom sets by words of their names and \
      descriptions, ignoring case. An entry's name is the name an include uses; \
      `read_library` keeps the file as a source.\
      """,
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "library" => %{
            "type" => "string",
            "enum" => Enum.map(Loge.Registry.libraries(), &Atom.to_string(&1.id())),
            "description" => "The library to search."
          },
          "query" => %{
            "type" => "string",
            "description" => "Words every entry holds; empty for the first entries."
          },
          "limit" => %{
            "type" => "integer",
            "minimum" => 1,
            "maximum" => 500,
            "description" => "How many entries at most, 50 by default."
          }
        },
        "required" => ["library", "query"],
        "additionalProperties" => false
      },
      "annotations" => %{"readOnlyHint" => true, "openWorldHint" => false}
    }
  end

  @impl true
  def call(%{"library" => id, "query" => query} = arguments, _progress) do
    {:ok, library} = Loge.Registry.library(id)

    library
    |> Loge.Library.search(query, limit: Map.get(arguments, "limit", 50))
    |> Enum.map(&%{"name" => &1.name, "description" => &1.description})
    |> then(&Tool.json(%{"entries" => &1}))
  end
end
