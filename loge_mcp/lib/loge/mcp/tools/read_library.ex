defmodule Loge.Mcp.Tools.ReadLibrary do
  @moduledoc """
  The `read_library` tool: reads a file of a `Loge.Library` by the name its index
  holds and keeps it as a source under a handle. A name outside the index is refused,
  so that no other name reaches `c:Loge.Library.read/2`.
  """

  @behaviour Loge.Mcp.Tool

  alias Loge.Mcp.{Handles, Text, Tool}

  @impl true
  def definition do
    %{
      "name" => "read_library",
      "title" => "Read a library file",
      "description" => """
      Reads a file of a library by its name, as `search_library` lists it, and keeps \
      it as a source under a handle: run it by handle instead of passing its text.\
      """,
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "library" => %{
            "type" => "string",
            "enum" => Enum.map(Loge.Registry.libraries(), &Atom.to_string(&1.id())),
            "description" => "The library."
          },
          "name" => %{"type" => "string", "description" => "The file's name."}
        },
        "required" => ["library", "name"],
        "additionalProperties" => false
      },
      "annotations" => %{
        "readOnlyHint" => false,
        "destructiveHint" => false,
        "idempotentHint" => false,
        "openWorldHint" => true
      }
    }
  end

  @impl true
  def call(%{"library" => id, "name" => name}, _progress) do
    {:ok, library} = Loge.Registry.library(id)

    with {:ok, text} <- read(library, name) do
      source = Loge.source(library.language(), text)
      handle = Handles.keep(source)

      {:ok, [Tool.text(Text.file(handle, source)), Tool.link(handle)],
       %{"handle" => handle, "language" => Atom.to_string(source.language), "text" => text}}
    end
  end

  @doc """
  The text of the file `name` of `library`, or why there is none: a name outside the
  index, or the library's reason.
  """
  @spec read(module(), String.t()) :: {:ok, String.t()} | {:error, String.t()}
  def read(library, name) do
    if Enum.any?(library.entries(), &(&1.name == name)) do
      case library.read(name, []) do
        {:ok, text} -> {:ok, text}
        {:error, reason} -> {:error, library.format_error(reason)}
      end
    else
      {:error, "#{library.label()} has no file #{inspect(name)}; search_library lists its files"}
    end
  end
end
