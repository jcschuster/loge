defmodule Loge.Mcp.Messages do
  @moduledoc false

  def meta do
    %{
      "io.modelcontextprotocol/protocolVersion" => "2026-07-28",
      "io.modelcontextprotocol/clientCapabilities" => %{}
    }
  end

  def request(method, params \\ %{}, id \\ 1) do
    %{
      "jsonrpc" => "2.0",
      "id" => id,
      "method" => method,
      "params" => Map.put(params, "_meta", meta())
    }
  end

  def call(tool, arguments, id \\ 1),
    do: request("tools/call", %{"name" => tool, "arguments" => arguments}, id)

  def handle(message) do
    test = self()
    Loge.Mcp.handle(message, &send(test, {:notified, &1}))
  end

  def result(message) do
    {:reply, %{"result" => result}} = handle(message)
    result
  end

  def tool(name, arguments) do
    %{"isError" => false, "structuredContent" => structured} = result(call(name, arguments))
    structured
  end

  def tool_error(name, arguments) do
    %{"isError" => true, "content" => [%{"type" => "text", "text" => text}]} =
      result(call(name, arguments))

    text
  end
end
