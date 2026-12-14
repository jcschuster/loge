defmodule Loge.Mcp.DoctestTest do
  use ExUnit.Case, async: true

  doctest Loge.Mcp.Json
  doctest Loge.Mcp.Schema
  doctest Loge.Mcp.Text
end
