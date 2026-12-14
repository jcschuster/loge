defmodule Loge.Mcp.Device do
  @moduledoc false

  # An IO device standing in for a pipe: lines pushed by the test are read in order,
  # a read waits for the next one, and what is written is sent to the test.

  def start_link do
    owner = self()
    {:ok, spawn_link(fn -> loop(owner, :queue.new(), nil) end)}
  end

  def push(device, line), do: send(device, {:push, line})

  def close(device), do: send(device, :close)

  defp loop(owner, lines, waiting) do
    receive do
      {:push, line} ->
        loop(owner, answer(:queue.in(line, lines), waiting), nil)

      :close ->
        loop(owner, answer(:queue.in(:eof, lines), waiting), nil)

      {:io_request, from, ref, {:get_line, _encoding, _prompt}} ->
        case :queue.out(lines) do
          {{:value, line}, rest} ->
            reply({from, ref}, line)
            loop(owner, rest, nil)

          {:empty, lines} ->
            loop(owner, lines, {from, ref})
        end

      {:io_request, from, ref, {:put_chars, _encoding, chars}} ->
        send(owner, {:written, IO.iodata_to_binary(chars)})
        send(from, {:io_reply, ref, :ok})
        loop(owner, lines, waiting)

      {:io_request, from, ref, _request} ->
        send(from, {:io_reply, ref, {:error, :request}})
        loop(owner, lines, waiting)
    end
  end

  defp answer(lines, nil), do: lines

  defp answer(lines, waiting) do
    {{:value, line}, rest} = :queue.out(lines)
    reply(waiting, line)
    rest
  end

  defp reply({from, ref}, :eof), do: send(from, {:io_reply, ref, :eof})
  defp reply({from, ref}, line), do: send(from, {:io_reply, ref, line})
end
