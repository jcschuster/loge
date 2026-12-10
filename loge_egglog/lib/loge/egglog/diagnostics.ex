defmodule Loge.Egglog.Diagnostics do
  @moduledoc """
  An egglog error as `Loge.Diagnostic`s on the program's source: one per place egglog
  names, each with egglog's message less the `In <span>: <quote>` line that leads it
  for each place. A place in the source is ranged by its bytes; a place in an included
  file is on line 1, the message prefixed `in '<file>': `.
  """

  alias Loge.{Diagnostic, Range}

  @typedoc """
  A place as egglog gives it: byte offsets into `file`, or into the source when `file`
  is `nil`, end exclusive.
  """
  @type location :: %{
          required(:file) => String.t() | nil,
          required(:start_byte) => non_neg_integer(),
          required(:end_byte) => non_neg_integer(),
          optional(atom()) => term()
        }

  @doc """
  The diagnostics of the error `message` egglog reports at `locations` in `source`,
  with `code`.
  """
  @spec new(binary(), String.t(), String.t(), [location()]) :: [Diagnostic.t()]
  def new(source, code, message, locations) do
    text = locations |> Enum.reduce(message, &drop_place/2) |> String.trim()
    Enum.map(locations, &diagnostic(source, code, text, &1))
  end

  defp drop_place(%{start_byte: start, end_byte: stop}, "In " <> message) do
    quote_size = stop - start
    [_span, quoted] = String.split(message, ": ", parts: 2)
    <<_quote::binary-size(^quote_size), "\n", rest::binary>> = quoted
    rest
  end

  defp diagnostic(source, code, text, %{file: nil, start_byte: start, end_byte: stop}),
    do: Diagnostic.new(code, :error, Range.from_offsets(source, start, stop - start), text)

  defp diagnostic(_source, code, text, %{file: file}),
    do: Diagnostic.new(code, :error, Range.new(1), "in '#{file}': " <> text)
end
