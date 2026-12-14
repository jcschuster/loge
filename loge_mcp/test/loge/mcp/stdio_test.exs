defmodule Loge.Mcp.StdioTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureIO
  import Loge.Mcp.Messages

  alias Loge.Mcp.{Device, Stdio}

  setup do
    {:ok, device} = Device.start_link()
    stdio = start_supervised!({Task, fn -> Stdio.serve(output: device, input: device) end})
    %{device: device, stdio: stdio}
  end

  defp send_line(device, message), do: Device.push(device, JSON.encode!(message) <> "\n")

  defp receive_message do
    assert_receive {:written, line}, 3_000
    assert String.ends_with?(line, "\n")
    refute String.contains?(String.trim_trailing(line, "\n"), "\n")
    JSON.decode!(line)
  end

  test "answers each request on a line of its own", %{device: device} do
    send_line(device, request("tools/list", %{}, "a"))

    assert %{"id" => "a", "result" => %{"tools" => [_ | _]}} = receive_message()
  end

  test "answers a request while another runs", %{device: device} do
    send_line(device, call("run", %{"engine" => "fake_solver", "input" => "WAIT"}, 1))
    send_line(device, request("tools/list", %{}, 2))

    assert %{"id" => 2} = receive_message()
    finish(device, 1)
  end

  test "a cancelled request ends its run and gets no reply", %{device: device} do
    send_line(device, call("run", %{"engine" => "fake_solver", "input" => "WAIT"}, 1))
    finish(device, 1)

    send_line(device, request("tools/list", %{}, 2))
    assert %{"id" => 2} = receive_message()
    refute_received {:written, _line}
  end

  test "sends the progress of a request before its reply", %{device: device} do
    message =
      call("run", %{"engine" => "fake_solver", "input" => "WAIT"}, 1)
      |> put_in(["params", "_meta", "progressToken"], 5)

    send_line(device, message)

    assert %{"method" => "notifications/progress", "params" => %{"progressToken" => 5}} =
             receive_message()

    finish(device, 1)
  end

  test "what the work of a request prints goes to standard error, not to the output" do
    {:ok, device} = Device.start_link()

    stderr =
      capture_io(:stderr, fn ->
        stdio = Task.async(fn -> Stdio.serve(input: device, output: device) end)
        send_line(device, call("run", %{"engine" => "fake_solver", "input" => "PRINT"}, 9))
        assert %{"id" => 9, "result" => %{"isError" => false}} = receive_message()
        Device.close(device)
        Task.await(stdio)
      end)

    assert stderr == "printed\n"
  end

  test "serving on standard output moves the logger to standard error" do
    {:ok, handler} = :logger.get_handler_config(:default)

    on_exit(fn ->
      :ok = :logger.remove_handler(:default)
      :ok = :logger.add_handler(:default, handler.module, handler)
    end)

    {:ok, device} = Device.start_link()
    Device.close(device)
    capture_io(fn -> Stdio.serve(input: device) end)

    assert {:ok, %{config: %{type: :standard_error}, formatter: formatter}} =
             :logger.get_handler_config(:default)

    assert formatter == handler.formatter
  end

  test "serving on another device leaves the logger alone", %{device: device} do
    Device.close(device)
    assert {:ok, %{config: %{type: :standard_io}}} = :logger.get_handler_config(:default)
  end

  test "answers a line that is no JSON with a parse error", %{device: device} do
    Device.push(device, "{\n")
    assert %{"error" => %{"code" => -32700}} = receive_message()
  end

  test "ends when its input ends", %{device: device, stdio: stdio} do
    send_line(device, call("run", %{"engine" => "fake_solver", "input" => "WAIT"}, 1))
    engine = await_registered(Loge.Mcp.Fake.Waiting)
    monitors = [Process.monitor(stdio), Process.monitor(engine)]

    Device.close(device)

    for monitor <- monitors, do: assert_receive({:DOWN, ^monitor, :process, _pid, _reason})
  end

  defp finish(device, id) do
    engine = await_registered(Loge.Mcp.Fake.Waiting)
    monitor = Process.monitor(engine)

    send_line(device, %{
      "jsonrpc" => "2.0",
      "method" => "notifications/cancelled",
      "params" => %{"requestId" => id}
    })

    assert_receive {:DOWN, ^monitor, :process, ^engine, _reason}
  end

  defp await_registered(name) do
    case Process.whereis(name) do
      nil ->
        Process.sleep(10)
        await_registered(name)

      pid ->
        pid
    end
  end
end
