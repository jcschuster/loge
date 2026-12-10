defmodule Loge.Tptp.Engines.SystemOnTptp do
  @moduledoc """
  The provers and model finders SystemOnTPTP offers at tptp.org, over
  `AtpClient.SystemOnTptp`.

  The `:system` control is a system name such as `"Vampire"`, resolved to the version
  SystemOnTPTP currently advertises; without it the configured default system runs.
  Each choice is of the kinds `"prover"` and `"model finder"` the system's latest
  version has as capabilities, tagged with the SPCs it accepts (`"FOF"`, `"TH0_NAR"`).
  `:time_limit` is the wall-clock limit in seconds. Every other option is one of
  `AtpClient.SystemOnTptp.query_system/3`. A cancelled
  run releases the connection, but the remote prover runs to its time limit.
  """

  @behaviour Loge.Engine

  alias AtpClient.{System, SystemOnTptp}
  alias AtpClient.SystemOnTptp.Systems
  alias Loge.Control
  alias Loge.Control.Choice
  alias Loge.Tptp.Backend

  @impl true
  def id, do: :system_on_tptp

  @impl true
  def label, do: "SystemOnTPTP"

  @impl true
  def languages, do: [:tptp]

  @impl true
  def task, do: :solve

  @impl true
  def config_schema, do: Backend.config_schema(SystemOnTptp)

  @impl true
  def configure(settings), do: Backend.configure(SystemOnTptp, settings)

  @impl true
  def verify(options), do: SystemOnTptp.verify(options)

  @impl true
  def roles, do: []

  @impl true
  def controls do
    [
      %Control{
        key: :system,
        type: :select,
        label: "System",
        choices: {:dynamic, &systems/0},
        default: "E"
      },
      %Control{key: :time_limit, type: :integer, label: "Time limit (s)", default: 5}
    ]
  end

  @impl true
  def run(input, options) do
    {system, options} = Keyword.pop(options, :system)

    with {:ok, input, options} <- Backend.prepare(input, options) do
      input
      |> query(system, Backend.time_limit(options, :time_limit_sec))
      |> Backend.outcome(id())
    end
  end

  @impl true
  def format_error(reason), do: Backend.format_error(reason)

  defp query(input, nil, options), do: SystemOnTptp.query(input, options)
  defp query(input, system, options), do: SystemOnTptp.query_system(input, system, options)

  defp systems do
    systems = SystemOnTptp.systems()
    ids = Enum.map(systems, & &1.id)

    for system <- systems,
        Systems.resolve(system.name, ids) == {:ok, system.id},
        kinds = kinds(System.capabilities(system)),
        kinds != [],
        do: %Choice{value: system.name, kinds: kinds, tags: system.spcs || []}
  end

  defp kinds(capabilities) do
    for {capability, kind} <- [prove: "prover", find_model: "model finder"],
        Map.has_key?(capabilities, capability),
        do: kind
  end
end
