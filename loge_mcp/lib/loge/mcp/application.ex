defmodule Loge.Mcp.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    Supervisor.start_link([Loge.Mcp.Handles], strategy: :one_for_one, name: Loge.Mcp.Supervisor)
  end
end
