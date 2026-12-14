defmodule Loge.Mcp do
  @moduledoc """
  The languages, engines and libraries registered with Loge as a server of the Model
  Context Protocol, revision 2026-07-28 (https://modelcontextprotocol.io/specification/2026-07-28).

  `handle/2` answers one JSON-RPC message, a request or a notification as JSON decodes
  it; a transport carries the messages. `Loge.Mcp.Stdio` is the stdio transport. The
  protocol has no session: every request carries its version in `_meta`, and what
  spans requests is a handle the client passes back (`Loge.Mcp.Handles`).

  The tools follow the two smart cells of `kino_loge`, linked by handles where a
  notebook links cells by variables:

    * `catalogue`: the languages and the engines that read each, with their tasks,
      roles and controls, from `Loge.Registry`;
    * `source`: a source kept under a handle and linted, as a Source cell binds one;
    * `run`: an engine run on an input, its roles and includes given as text or by
      handle, the outcome kept under a handle, as an Engine cell binds one;
    * `search_library` and `read_library`: the files of a `Loge.Library`.

  Resources are read through two templates: `loge://handles/{handle}`, the text a
  handle holds as an input, and `loge://libraries/{library}/{+name}`, a library's
  file, whose arguments `completion/complete` completes.

  An option of `run` is a control of the engine, never a setting: settings, such as
  the executable a tool runs, are the server's (`Loge.configure!/2`).
  """

  alias Loge.Mcp.{Resources, Tool, Tools}

  @protocol "2026-07-28"
  @server_version Mix.Project.config()[:version]
  @ttl :timer.hours(1)

  @codes %{
    parse_error: -32700,
    invalid_request: -32600,
    method_not_found: -32601,
    invalid_params: -32602,
    internal_error: -32603,
    header_mismatch: -32020,
    unsupported_protocol_version: -32022
  }

  @tools [Tools.Catalogue, Tools.Source, Tools.Run, Tools.SearchLibrary, Tools.ReadLibrary]

  @methods ~w(server/discover tools/list tools/call resources/list resources/templates/list
              resources/read completion/complete)

  @typedoc "A JSON-RPC response or notification, as JSON encodes it."
  @type message :: %{String.t() => term()}

  @typedoc """
  Sends a notification about the request being handled, such as its progress, to the
  client; the transport decides how.
  """
  @type notify :: (message() -> term())

  @typedoc """
  Reports the progress of the request being handled: `"progress"`, and optionally
  `"total"` and `"message"`. Reports nothing when the request asked for no progress.
  """
  @type progress :: (%{String.t() => term()} -> term())

  @typedoc "Why a request fails, each a JSON-RPC error code of the protocol."
  @type reason ::
          :parse_error
          | :invalid_request
          | :method_not_found
          | :invalid_params
          | :internal_error
          | :header_mismatch
          | :unsupported_protocol_version

  @typedoc "A failed request: the reason, a sentence, and data for the error's `data` member."
  @type error :: {reason(), String.t(), term()}

  @doc """
  Answers a message: `{:reply, response}` for a request and for a message that is
  neither a request nor a notification, `:noreply` for a notification. `notify` sends
  the notifications that concern the request, before its response.
  """
  @spec handle(term(), notify()) :: {:reply, message()} | :noreply
  def handle(%{"jsonrpc" => "2.0", "id" => id, "method" => method} = message, notify)
      when (is_binary(id) or is_integer(id)) and is_binary(method) do
    case request(method, Map.get(message, "params", %{}), notify) do
      {:ok, result} -> {:reply, %{"jsonrpc" => "2.0", "id" => id, "result" => complete(result)}}
      {:error, {reason, text, data}} -> {:reply, error(id, reason, text, data)}
    end
  end

  def handle(%{"jsonrpc" => "2.0", "method" => method} = message, _notify)
      when is_binary(method) and not is_map_key(message, "id"),
      do: :noreply

  def handle(_message, _notify),
    do: {:reply, error(nil, :invalid_request, "Not a JSON-RPC 2.0 request or notification")}

  @doc "The error response for a request `id`, `nil` where the request has none to read."
  @spec error(String.t() | integer() | nil, reason(), String.t(), term()) :: message()
  def error(id, reason, text, data \\ nil) do
    error =
      %{"code" => Map.fetch!(@codes, reason), "message" => text}
      |> put_present("data", data)

    put_present(%{"jsonrpc" => "2.0", "error" => error}, "id", id)
  end

  @doc "The response to a message that is not JSON."
  @spec parse_error() :: message()
  def parse_error, do: error(nil, :parse_error, "Parse error: the message is not JSON")

  @doc "The protocol revisions the server speaks."
  @spec versions() :: [String.t()]
  def versions, do: [@protocol]

  defp request("initialize", params, _notify) do
    requested = if is_map(params), do: params["protocolVersion"]

    {:error,
     {:unsupported_protocol_version,
      "Unsupported protocol version: this server speaks MCP #{@protocol}, without initialize",
      %{"supported" => versions(), "requested" => requested}}}
  end

  defp request(method, params, notify) when is_map(params) do
    with :ok <- check(params["_meta"]),
         do: call(method, params, progress(params["_meta"], notify))
  end

  defp request(_method, _params, _notify),
    do: {:error, {:invalid_params, "The params of a request are an object", nil}}

  defp check(%{"io.modelcontextprotocol/protocolVersion" => @protocol} = meta) do
    if is_map(meta["io.modelcontextprotocol/clientCapabilities"]),
      do: :ok,
      else: missing("io.modelcontextprotocol/clientCapabilities")
  end

  defp check(%{"io.modelcontextprotocol/protocolVersion" => version}) when is_binary(version) do
    {:error,
     {:unsupported_protocol_version, "Unsupported protocol version",
      %{"supported" => versions(), "requested" => version}}}
  end

  defp check(_meta), do: missing("io.modelcontextprotocol/protocolVersion")

  defp missing(field),
    do: {:error, {:invalid_params, "The request has no #{field} in its _meta", nil}}

  defp progress(%{"progressToken" => token}, notify) when is_binary(token) or is_integer(token) do
    fn params ->
      notify.(%{
        "jsonrpc" => "2.0",
        "method" => "notifications/progress",
        "params" => Map.put(params, "progressToken", token)
      })
    end
  end

  defp progress(_meta, _notify), do: fn _params -> :ok end

  defp call("server/discover", _params, _progress) do
    {:ok,
     cacheable(
       %{
         "supportedVersions" => versions(),
         "capabilities" => %{"tools" => %{}, "resources" => %{}, "completions" => %{}},
         "instructions" => instructions()
       },
       "public"
     )}
  end

  defp call("tools/list", params, _progress) do
    with :ok <- first_page(params),
         do: {:ok, cacheable(%{"tools" => Enum.map(@tools, & &1.definition())}, "public")}
  end

  defp call("tools/call", %{"name" => name} = params, progress) when is_binary(name) do
    case Enum.find(@tools, &(&1.definition()["name"] == name)) do
      nil -> {:error, {:invalid_params, "Unknown tool: #{name}", nil}}
      tool -> {:ok, Tool.call(tool, Map.get(params, "arguments", %{}), progress)}
    end
  end

  defp call("resources/list", params, _progress) do
    with :ok <- first_page(params), do: {:ok, cacheable(%{"resources" => []}, "public")}
  end

  defp call("resources/templates/list", params, _progress) do
    with :ok <- first_page(params),
         do: {:ok, cacheable(%{"resourceTemplates" => Resources.templates()}, "public")}
  end

  defp call("resources/read", %{"uri" => uri}, _progress) when is_binary(uri) do
    case Resources.read(uri) do
      {:ok, contents, scope} -> {:ok, cacheable(%{"contents" => contents}, scope)}
      {:error, reason} -> {:error, {:invalid_params, reason, %{"uri" => uri}}}
    end
  end

  defp call("completion/complete", params, _progress) do
    case Resources.complete(params) do
      {:ok, completion} -> {:ok, %{"completion" => completion}}
      :error -> {:error, {:invalid_params, "No completion for this reference", nil}}
    end
  end

  defp call(method, _params, _progress) when method in @methods,
    do: {:error, {:invalid_params, "Invalid params for #{method}", nil}}

  defp call(method, _params, _progress),
    do: {:error, {:method_not_found, "Method not found: #{method}", nil}}

  defp first_page(%{"cursor" => _cursor}),
    do: {:error, {:invalid_params, "Invalid cursor: every list is one page", nil}}

  defp first_page(_params), do: :ok

  defp cacheable(result, scope), do: Map.merge(result, %{"ttlMs" => @ttl, "cacheScope" => scope})

  defp complete(result) do
    Map.merge(result, %{
      "resultType" => "complete",
      "_meta" => %{
        "io.modelcontextprotocol/serverInfo" => %{
          "name" => "loge",
          "title" => "Loge",
          "version" => @server_version
        }
      }
    })
  end

  defp instructions do
    languages = Enum.map_join(Loge.Registry.languages(), ", ", & &1.label())
    hours = div(Loge.Mcp.Handles.lifetime(), :timer.hours(1))

    """
    Loge runs logic engines on sources in #{languages}. An engine solves its input, \
    checks it, or translates it into another language under a stated relation; \
    `catalogue` lists the engines that read each language, with their options. A \
    question the language has syntax for, such as a conjecture or a query, is part of \
    the source, never an option. `run` runs an engine and keeps the outcome under a \
    handle; `source` keeps a source and lints it. Pass {"handle": h} wherever a source \
    is asked for: the output of a translation becomes the input of the next run \
    without its text passing through you. Handles last #{hours} hours.\
    """
  end

  defp put_present(map, _key, nil), do: map
  defp put_present(map, key, value), do: Map.put(map, key, value)
end
