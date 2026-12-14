defmodule Loge.Mcp.Resources do
  @moduledoc """
  The resources, read through two templates and listed by none: `loge://handles/{handle}`,
  the text a handle holds as an input (an outcome's output, or its raw output where it
  has none), and `loge://libraries/{library}/{+name}`, a file of a library by the name
  its index holds.

  `complete/1` completes a library's id by prefix and a file's name by the library's
  search. Handles are never completed: a handle is known only to whom it was given.
  """

  alias Loge.Mcp.{Handles, Tools.ReadLibrary}

  @handles "loge://handles/{handle}"
  @libraries "loge://libraries/{library}/{+name}"
  @completions 100

  @doc "The resource templates, as `resources/templates/list` lists them."
  @spec templates() :: [%{String.t() => String.t()}]
  def templates do
    [
      %{
        "uriTemplate" => @handles,
        "name" => "handle",
        "title" => "Kept source or outcome",
        "description" =>
          "What a handle holds, as the text an engine reads: a source, or an outcome's output.",
        "mimeType" => "text/plain"
      },
      %{
        "uriTemplate" => @libraries,
        "name" => "library-file",
        "title" => "Library file",
        "description" => "A file of a library, by the name an include uses.",
        "mimeType" => "text/plain"
      }
    ]
  end

  @doc """
  The contents of the resource at `uri` and the scope a client may cache them in, or
  why there are none.
  """
  @spec read(String.t()) :: {:ok, [map()], String.t()} | {:error, String.t()}
  def read("loge://handles/" <> handle = uri) do
    case Handles.fetch(URI.decode(handle)) do
      {:ok, value} ->
        {:ok, contents(uri, IO.iodata_to_binary(Loge.Input.to_iodata(value))), "private"}

      :error ->
        {:error, "Resource not found: no handle #{inspect(handle)}"}
    end
  end

  def read("loge://libraries/" <> path = uri) do
    with [id, name] <- String.split(path, "/", parts: 2),
         {:ok, library} <- Loge.Registry.library(URI.decode(id)),
         {:ok, text} <- ReadLibrary.read(library, URI.decode(name)) do
      {:ok, contents(uri, text), "public"}
    else
      {:error, reason} -> {:error, "Resource not found: " <> reason}
      _none -> {:error, "Resource not found: no library file at #{uri}"}
    end
  end

  def read(uri), do: {:error, "Resource not found: #{uri} is no loge:// resource"}

  @doc """
  The `completion` of a `completion/complete` request's params, or `:error` for a
  reference to no template of the server.
  """
  @spec complete(map()) :: {:ok, map()} | :error
  def complete(
        %{
          "ref" => %{"type" => "ref/resource", "uri" => @libraries},
          "argument" => %{"name" => argument, "value" => value}
        } = params
      )
      when is_binary(value) do
    values = library_values(argument, value, get_in(params, ["context", "arguments"]) || %{})

    {:ok,
     %{"values" => Enum.take(values, @completions), "hasMore" => length(values) > @completions}}
  end

  def complete(%{"ref" => %{"type" => "ref/resource", "uri" => @handles}}),
    do: {:ok, %{"values" => [], "hasMore" => false}}

  def complete(_params), do: :error

  defp library_values("library", prefix, _context) do
    for library <- Loge.Registry.libraries(),
        id = Atom.to_string(library.id()),
        String.starts_with?(id, prefix),
        do: id
  end

  defp library_values("name", query, %{"library" => id}) when is_binary(id) do
    case Loge.Registry.library(id) do
      {:ok, library} ->
        library |> Loge.Library.search(query, limit: @completions + 1) |> Enum.map(& &1.name)

      :error ->
        []
    end
  end

  defp library_values(_argument, _value, _context), do: []

  defp contents(uri, text),
    do: [%{"uri" => uri, "mimeType" => "text/plain", "text" => Loge.Mcp.Json.text(text)}]
end
