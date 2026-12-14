defmodule Loge.Mcp.Schema do
  @moduledoc """
  Checks a tool's arguments against its input schema, so a tool reads only values of
  the shape it declares. The schemas are JSON Schema; the check knows the keywords the
  tools use: `type` (`"object"`, `"string"`, `"integer"`, `"boolean"`), `enum`,
  `anyOf`, `properties`, `required`, `additionalProperties`, `minimum` and `maximum`.
  """

  @typedoc "A JSON Schema, as JSON decodes it."
  @type t :: %{String.t() => term()}

  @doc """
  `:ok`, or a sentence naming the first argument that does not fit.

      iex> schema = %{"type" => "object", "properties" => %{"n" => %{"type" => "integer"}}, "required" => ["n"]}
      iex> Loge.Mcp.Schema.check(schema, %{"n" => "1"})
      {:error, "n is not an integer"}
  """
  @spec check(t(), term()) :: :ok | {:error, String.t()}
  def check(schema, arguments), do: check(schema, arguments, "arguments")

  defp check(%{"anyOf" => schemas}, value, path) do
    if Enum.any?(schemas, &(check(&1, value, path) == :ok)),
      do: :ok,
      else: {:error, "#{path} is not #{Enum.map_join(schemas, " or ", &kind/1)}"}
  end

  defp check(%{"enum" => values}, value, path) do
    if value in values,
      do: :ok,
      else: {:error, "#{path} is #{inspect(value)}, not one of #{Enum.join(values, ", ")}"}
  end

  defp check(%{"type" => "object"} = schema, value, path) when is_map(value) do
    properties = Map.get(schema, "properties", %{})

    with :ok <- known(schema, properties, value, path),
         :ok <- present(Map.get(schema, "required", []), value, path) do
      all(value, fn {key, item} ->
        check(Map.get(properties, key, schema["additionalProperties"]), item, at(path, key))
      end)
    end
  end

  defp check(%{"type" => "string"}, value, _path) when is_binary(value), do: :ok
  defp check(%{"type" => "boolean"}, value, _path) when is_boolean(value), do: :ok

  defp check(%{"type" => "integer"} = schema, value, path) when is_integer(value) do
    if value >= Map.get(schema, "minimum", value) and value <= Map.get(schema, "maximum", value),
      do: :ok,
      else: {:error, "#{path} is #{value}, out of #{schema["minimum"]}..#{schema["maximum"]}"}
  end

  defp check(%{"type" => _type} = schema, _value, path),
    do: {:error, "#{path} is not #{kind(schema)}"}

  defp check(_any, _value, _path), do: :ok

  defp known(%{"additionalProperties" => false}, properties, value, path) do
    case Map.keys(value) -- Map.keys(properties) do
      [] -> :ok
      [key | _] -> {:error, "#{at(path, key)} is not an argument; there are #{names(properties)}"}
    end
  end

  defp known(_schema, _properties, _value, _path), do: :ok

  defp present(required, value, path) do
    case Enum.reject(required, &Map.has_key?(value, &1)) do
      [] -> :ok
      [key | _] -> {:error, "#{at(path, key)} is missing"}
    end
  end

  defp all(map, check) do
    Enum.find_value(map, :ok, fn entry ->
      case check.(entry) do
        :ok -> nil
        error -> error
      end
    end)
  end

  defp kind(%{"type" => "object", "required" => [key]}), do: "an object with #{key}"
  defp kind(%{"type" => type}) when type in ["object", "integer"], do: "an " <> type
  defp kind(%{"type" => type}), do: "a " <> type

  defp names(properties), do: properties |> Map.keys() |> Enum.sort() |> Enum.join(", ")

  defp at("arguments", key), do: key
  defp at(path, key), do: "#{path}.#{key}"
end
