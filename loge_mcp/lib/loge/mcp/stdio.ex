defmodule Loge.Mcp.Stdio do
  @moduledoc """
  The stdio transport (https://modelcontextprotocol.io/specification/2026-07-28/basic/transports#stdio):
  one JSON-RPC message per line, read from `:input` and written to `:output`, both
  `:stdio` by default.

  Each request is handled in a process of its own under `Loge.Run`, so a long run
  does not hold up the next request. `notifications/cancelled` ends the request it
  names, and the engine run in it; a cancelled request gets no response.

  The output carries messages only. The processes serving requests have standard
  error as their group leader, so what their work prints, such as the output of a
  `Loge.Peer`, goes there; and when the output is standard output, the logger's
  default handler is moved from standard output to standard error. What printed to
  standard output before `serve/1` was called, such as `Mix.install/2` compiling, is
  not taken back.
  """

  @doc """
  Serves until the input ends, then ends the requests still running and returns.
  Options are `:input` and `:output`, IO devices.
  """
  @spec serve(keyword()) :: :ok
  def serve(options \\ []) do
    options = Keyword.validate!(options, input: :stdio, output: :stdio)
    claim(options[:output])
    [input, output] = Enum.map([options[:input], options[:output]], &device/1)
    Process.group_leader(self(), Process.whereis(:standard_error))
    server = self()
    reader = spawn_link(fn -> read(input, server) end)
    loop(%{reader: reader, output: output, requests: %{}})
  end

  defp claim(:stdio) do
    case :logger.get_handler_config(:default) do
      {:ok, %{module: :logger_std_h, config: %{type: :standard_io}} = handler} ->
        :ok = :logger.remove_handler(:default)

        :ok =
          :logger.add_handler(
            :default,
            :logger_std_h,
            put_in(handler.config.type, :standard_error)
          )

      _elsewhere ->
        :ok
    end
  end

  defp claim(_device), do: :ok

  defp device(:stdio), do: Process.group_leader()
  defp device(device), do: device

  defp read(input, server) do
    case IO.read(input, :line) do
      line when is_binary(line) ->
        send(server, {:line, self(), line})
        read(input, server)

      _eof_or_error ->
        send(server, {:eof, self()})
    end
  end

  defp loop(%{reader: reader, output: output, requests: requests} = state) do
    receive do
      {:line, ^reader, line} ->
        state |> receive_line(line) |> loop()

      {:eof, ^reader} ->
        Enum.each(requests, fn {_ref, {_id, task}} -> Task.shutdown(task, :brutal_kill) end)

      {ref, result} when is_map_key(requests, ref) ->
        Process.demonitor(ref, [:flush])
        with {:reply, line} <- result, do: IO.write(output, line)
        loop(%{state | requests: Map.delete(requests, ref)})

      {:DOWN, ref, :process, _pid, reason} when is_map_key(requests, ref) ->
        {id, _task} = requests[ref]

        error =
          Loge.Mcp.error(id, :internal_error, "Internal error: " <> Exception.format_exit(reason))

        IO.write(output, line(error))
        loop(%{state | requests: Map.delete(requests, ref)})
    end
  end

  defp receive_line(state, line) do
    case JSON.decode(line) do
      {:ok, %{"method" => "notifications/cancelled", "params" => %{"requestId" => id}}} ->
        cancel(state, id)

      {:ok, message} ->
        start(state, message)

      {:error, _reason} ->
        IO.write(state.output, line(Loge.Mcp.parse_error()))
        state
    end
  end

  defp start(%{output: output} = state, message) do
    notify = &IO.write(output, line(&1))

    task =
      Loge.Run.async(fn ->
        with {:reply, response} <- Loge.Mcp.handle(message, notify), do: {:reply, line(response)}
      end)

    put_in(state.requests[task.ref], {if(is_map(message), do: message["id"]), task})
  end

  defp cancel(state, id) do
    case Enum.find(state.requests, fn {_ref, {request, _task}} -> request == id end) do
      {ref, {_id, task}} ->
        Task.shutdown(task, :brutal_kill)
        %{state | requests: Map.delete(state.requests, ref)}

      nil ->
        state
    end
  end

  defp line(message), do: [JSON.encode_to_iodata!(message), ?\n]
end
