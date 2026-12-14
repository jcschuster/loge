defmodule Loge.Mcp.HandlesTest do
  use ExUnit.Case, async: true

  alias Loge.Mcp.Handles

  test "keeps a value under a handle no one can guess" do
    source = Loge.source(:fake, "p.")
    handle = Handles.keep(source)

    assert {:ok, ^source} = Handles.fetch(handle)
    assert byte_size(handle) == 22
    refute handle == Handles.keep(source)
  end

  test "fetches nothing for a handle it never gave" do
    assert Handles.fetch("none") == :error
  end

  test "forgets a value once its lifetime is over" do
    store = start_supervised!({Handles, name: :short, lifetime: 0})
    handle = Handles.keep(:short, "p.")

    assert Handles.fetch(:short, handle) == :error

    send(store, :sweep)
    :sys.get_state(store)
    assert :ets.lookup(:short, handle) == []
  end

  test "states how long the default store keeps a value" do
    assert Handles.lifetime() == :timer.hours(24)
  end
end
