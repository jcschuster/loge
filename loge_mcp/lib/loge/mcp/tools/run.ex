defmodule Loge.Mcp.Tools.Run do
  @moduledoc """
  The `run` tool: runs an engine on an input with `Loge.run/3` and keeps the outcome
  under a handle. The input, the roles' values and the includes are text or handles;
  an outcome given as input is its output, so a translation's handle is the input of
  the next run.

  Options are the engine's controls, read with `Loge.Control.cast/2`. A setting of the
  engine is no option here: settings, such as the executable it runs, are the server's.
  While the engine runs, progress counts the seconds elapsed toward its `time_limit`.
  """

  @behaviour Loge.Mcp.Tool

  alias Loge.{Control, Role}
  alias Loge.Mcp.{Handles, Json, Text, Tool}

  @impl true
  def definition do
    %{
      "name" => "run",
      "title" => "Run an engine",
      "description" => """
      Runs an engine on an input and keeps the outcome under a handle. The outcome \
      has a status (an SZS status such as Theorem or Satisfiable, or Yes, No, \
      Conformant, Nonconformant), views such as models or answer tables, and the \
      output of a translation. Pass the handle as the input of another run to run on \
      that output. `catalogue` lists each engine's options and roles.\
      """,
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "engine" => %{
            "type" => "string",
            "enum" => Enum.map(Loge.Registry.engines(), &Atom.to_string(&1.id())),
            "description" => "The engine to run."
          },
          "input" =>
            Tool.source_schema(
              "The source to run on, as text in a language the engine reads, or by handle."
            ),
          "options" => %{
            "type" => "object",
            "description" => "The engine's controls by key; an option left out has its default."
          },
          "roles" => %{
            "type" => "object",
            "description" => "The sources the engine's roles read, by the role's key.",
            "additionalProperties" => Tool.source_schema("The source of the role.")
          },
          "includes" => %{
            "type" => "object",
            "description" =>
              "The sources the input includes, by the name its includes use, beyond those a kept source carries.",
            "additionalProperties" => Tool.source_schema("An included source.")
          }
        },
        "required" => ["engine", "input"],
        "additionalProperties" => false
      },
      "annotations" => %{
        "readOnlyHint" => false,
        "destructiveHint" => false,
        "idempotentHint" => false,
        "openWorldHint" => true
      }
    }
  end

  @impl true
  def call(%{"engine" => id, "input" => input} = arguments, progress) do
    {:ok, engine} = Loge.Registry.engine(id)

    with {:ok, input} <- Tool.source(input),
         {:ok, controls} <- controls(engine, Map.get(arguments, "options", %{})),
         {:ok, roles} <- roles(engine, Map.get(arguments, "roles", %{})),
         {:ok, includes} <- includes(Map.get(arguments, "includes", %{})),
         options = controls ++ roles ++ includes,
         {:ok, outcome} <-
           Tool.supervised(
             fn -> Loge.run(engine, input, options) end,
             report(engine, options, progress)
           ) do
      handle = Handles.keep(outcome)

      {:ok, [Tool.text(Text.outcome(outcome, handle)), Tool.link(handle)],
       Map.put(Json.outcome(outcome), "handle", handle)}
    else
      {:error, exception} when is_exception(exception) -> {:error, Exception.message(exception)}
      {:error, reason} -> {:error, reason}
    end
  end

  defp controls(engine, options) do
    controls = engine.controls()

    Enum.reduce_while(options, {:ok, []}, fn {key, value}, {:ok, read} ->
      case Enum.find(controls, &(Atom.to_string(&1.key) == key)) do
        nil ->
          {:halt,
           {:error, "#{engine.id()} has no option #{key}; its options are #{keys(controls)}"}}

        control ->
          case Control.cast(control, value) do
            {:ok, value} -> {:cont, {:ok, [{control.key, value} | read]}}
            :error -> {:halt, {:error, refusal(control, value)}}
          end
      end
    end)
  end

  defp refusal(%Control{type: :select} = control, value) do
    "#{inspect(value)} is not a choice of #{control.key}; its choices are " <>
      Enum.map_join(Control.choices(control), ", ", &to_string(&1.value))
  end

  defp refusal(%Control{type: type} = control, value),
    do: "#{inspect(value)} is not a value of #{control.key}, which takes #{type}"

  defp roles(engine, values) do
    roles = engine.roles()

    Enum.reduce_while(values, {:ok, []}, fn {key, argument}, {:ok, read} ->
      with %Role{key: role} <- Enum.find(roles, &(Atom.to_string(&1.key) == key)),
           {:ok, value} <- Tool.source(argument) do
        {:cont, {:ok, [{role, value} | read]}}
      else
        nil ->
          {:halt, {:error, "#{engine.id()} has no role #{key}; its roles are #{keys(roles)}"}}

        error ->
          {:halt, error}
      end
    end)
  end

  defp includes(arguments) when map_size(arguments) == 0, do: {:ok, []}

  defp includes(arguments) do
    with {:ok, includes} <- Tool.sources(arguments), do: {:ok, [includes: includes]}
  end

  defp report(engine, options, progress) do
    total = total(engine, options)

    fn seconds ->
      progress.(
        Map.merge(total, %{"progress" => seconds, "message" => "#{engine.label()}: #{seconds} s"})
      )
    end
  end

  defp total(engine, options) do
    with %Control{default: default} <- Enum.find(engine.controls(), &(&1.key == :time_limit)),
         limit when is_integer(limit) <- Keyword.get(options, :time_limit, default) do
      %{"total" => limit}
    else
      _none -> %{}
    end
  end

  defp keys([]), do: "none"
  defp keys(items), do: Enum.map_join(items, ", ", &Atom.to_string(&1.key))
end
