defmodule Loge.Mcp.Tool do
  @moduledoc """
  A tool of the server: its definition as `tools/list` lists it, and the call.

  `call/3` checks the arguments against the definition's input schema
  (`Loge.Mcp.Schema`) before the tool sees them, and makes the result a
  `CallToolResult`: a failure is a result with `isError`, its text the sentence the
  tool returned, so that the model reads why and can correct the call.

  The functions after `call/3` are what the tools share: reading a source given as
  text or by handle, running work under `Loge.Run`, and the content blocks of a result.
  """

  alias Loge.Mcp.{Handles, Schema}

  @typedoc "Reports the progress of a call, as `t:Loge.Mcp.progress/0`."
  @type progress :: Loge.Mcp.progress()

  @typedoc "A content block of a result."
  @type content :: %{String.t() => term()}

  @typedoc "What a tool returns: its content and its structured content, or why it failed."
  @type result :: {:ok, [content()], Loge.Mcp.Json.t()} | {:error, String.t()}

  @doc """
  The tool as `tools/list` lists it: `"name"`, `"title"`, `"description"`,
  `"inputSchema"` and `"annotations"`.
  """
  @callback definition() :: %{String.t() => term()}

  @doc "Calls the tool with arguments that fit its input schema."
  @callback call(arguments :: map(), progress()) :: result()

  @doc "Calls `tool` and returns its `CallToolResult`."
  @spec call(module(), term(), progress()) :: map()
  def call(tool, arguments, progress) do
    with :ok <- Schema.check(tool.definition()["inputSchema"], arguments),
         {:ok, content, structured} <- tool.call(arguments, progress) do
      %{"content" => content, "structuredContent" => structured, "isError" => false}
    else
      {:error, reason} -> %{"content" => [text(reason)], "isError" => true}
    end
  end

  @doc """
  The schema of a source given as text or by handle: a string, or `{"handle": h}`.
  """
  @spec source_schema(String.t()) :: Schema.t()
  def source_schema(description) do
    %{
      "description" => description,
      "anyOf" => [
        %{"type" => "string"},
        %{
          "type" => "object",
          "properties" => %{"handle" => %{"type" => "string"}},
          "required" => ["handle"],
          "additionalProperties" => false
        }
      ]
    }
  end

  @doc "The value of an argument of `source_schema/1`: the text, or what the handle holds."
  @spec source(String.t() | %{String.t() => String.t()}) ::
          {:ok, Loge.Input.t()} | {:error, String.t()}
  def source(text) when is_binary(text), do: {:ok, text}

  def source(%{"handle" => handle}) do
    case Handles.fetch(handle) do
      {:ok, value} -> {:ok, value}
      :error -> {:error, "There is no handle #{inspect(handle)}; a handle lasts #{hours()} hours"}
    end
  end

  @doc "The values of a map of sources by name, such as includes."
  @spec sources(map()) :: {:ok, %{String.t() => Loge.Input.t()}} | {:error, String.t()}
  def sources(sources) do
    Enum.reduce_while(sources, {:ok, %{}}, fn {name, argument}, {:ok, values} ->
      case source(argument) do
        {:ok, value} -> {:cont, {:ok, Map.put(values, name, value)}}
        error -> {:halt, error}
      end
    end)
  end

  @doc """
  Runs `fun` under `Loge.Run` and returns its result, or why it crashed. While it runs,
  `report` is called each second with the seconds elapsed; the work ends when the
  caller does.
  """
  @spec supervised((-> result), (pos_integer() -> term())) :: result | {:error, String.t()}
        when result: term()
  def supervised(fun, report) do
    await(Loge.Run.async(fun), 1, report)
  end

  defp await(task, second, report) do
    case Task.yield(task, 1_000) do
      {:ok, result} ->
        result

      {:exit, reason} ->
        {:error, "The work crashed: " <> Exception.format_exit(reason)}

      nil ->
        report.(second)
        await(task, second + 1, report)
    end
  end

  defp hours, do: div(Handles.lifetime(), :timer.hours(1))

  @doc "A text content block."
  @spec text(String.t()) :: content()
  def text(text), do: %{"type" => "text", "text" => text}

  @doc "A link to what `handle` holds, read as the resource `loge://handles/{handle}`."
  @spec link(Handles.handle()) :: content()
  def link(handle) do
    %{
      "type" => "resource_link",
      "uri" => "loge://handles/" <> handle,
      "name" => handle,
      "mimeType" => "text/plain"
    }
  end

  @doc "A result whose text is its structured content as JSON."
  @spec json(Loge.Mcp.Json.t()) :: result()
  def json(structured), do: {:ok, [text(JSON.encode!(structured))], structured}
end
