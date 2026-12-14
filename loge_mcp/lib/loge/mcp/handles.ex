defmodule Loge.Mcp.Handles do
  @moduledoc """
  The sources and outcomes a client refers to across requests, each under a handle the
  server makes: 16 random bytes, URL-safe Base64, so that a handle is a name no one
  guesses. A store keeps a value for `:lifetime` milliseconds, 24 hours by default
  (`lifetime/0`); past it the value is gone, and a sweep every ten minutes frees it.

  The values live in an ETS table named after the store, which any process writes and
  reads; the store's process owns the table and sweeps it.
  """

  use GenServer

  @lifetime :timer.hours(24)
  @sweep :timer.minutes(10)

  @typedoc "The name of a kept value."
  @type handle :: String.t()

  @doc "How long the default store keeps a value, in milliseconds."
  @spec lifetime() :: pos_integer()
  def lifetime, do: @lifetime

  @doc "Starts a store. Options are `:name`, `Loge.Mcp.Handles` by default, and `:lifetime`."
  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(options) do
    options = Keyword.validate!(options, name: __MODULE__, lifetime: @lifetime)
    GenServer.start_link(__MODULE__, options, name: options[:name])
  end

  @doc "Keeps `value` and returns its handle."
  @spec keep(atom(), term()) :: handle()
  def keep(store \\ __MODULE__, value) do
    handle = Base.url_encode64(:crypto.strong_rand_bytes(16), padding: false)
    [{:lifetime, lifetime}] = :ets.lookup(store, :lifetime)
    true = :ets.insert(store, {handle, value, now() + lifetime})
    handle
  end

  @doc "The value kept under `handle`, or `:error` when there is none or its lifetime is over."
  @spec fetch(atom(), handle()) :: {:ok, term()} | :error
  def fetch(store \\ __MODULE__, handle) when is_binary(handle) do
    now = now()

    case :ets.lookup(store, handle) do
      [{^handle, value, expires}] when expires > now -> {:ok, value}
      _none -> :error
    end
  end

  @impl true
  def init(options) do
    store = :ets.new(options[:name], [:named_table, :public, read_concurrency: true])
    :ets.insert(store, {:lifetime, options[:lifetime]})
    Process.send_after(self(), :sweep, @sweep)
    {:ok, store}
  end

  @impl true
  def handle_info(:sweep, store) do
    :ets.select_delete(store, [{{:_, :_, :"$1"}, [{:"=<", :"$1", now()}], [true]}])
    Process.send_after(self(), :sweep, @sweep)
    {:noreply, store}
  end

  defp now, do: System.monotonic_time(:millisecond)
end
