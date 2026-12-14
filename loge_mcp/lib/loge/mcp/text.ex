defmodule Loge.Mcp.Text do
  @moduledoc """
  Loge's values as Markdown for a model to read: what a tool call returns as text, beside
  the same values as JSON (`Loge.Mcp.Json`).

  An outcome reads as the Result tab of a cell: the verdict and the handle, each view,
  then the output in a fence of its language. An outcome without output shows its raw
  output instead, since that is the text it is as an input. A fence is one backtick
  longer than the longest run of backticks in its text.
  """

  alias Loge.{Diagnostic, Outcome, Range, Verdict}
  alias Loge.Mcp.Json

  @doc """
  An outcome kept under `handle`.

      iex> outcome = %Loge.Outcome{status: :unsatisfiable, problem: :satisfiability, raw: "s UNSATISFIABLE", engine: :clasp}
      iex> Loge.Mcp.Text.outcome(outcome, "h")
      "Unsatisfiable (UNS)\\nHandle: h\\n\\nRaw output:\\n```\\ns UNSATISFIABLE\\n```"
  """
  @spec outcome(Outcome.t(), String.t()) :: String.t()
  def outcome(%Outcome{} = outcome, handle) do
    verdict = Verdict.of(outcome.status, outcome.problem)

    heading =
      [name(verdict), verdict.description, verdict.legend, "Handle: " <> handle]
      |> Enum.reject(&is_nil/1)
      |> Enum.join("\n")

    Enum.join([heading | Enum.map(outcome.views, &view/1)] ++ result(outcome), "\n\n")
  end

  @doc """
  A source kept under `handle`, with its diagnostics.

      iex> Loge.Mcp.Text.source("h", [])
      "Handle: h\\n\\nNo diagnostics."
  """
  @spec source(String.t(), [Diagnostic.t()]) :: String.t()
  def source(handle, []), do: "Handle: #{handle}\n\nNo diagnostics."

  def source(handle, diagnostics),
    do: "Handle: #{handle}\n\nDiagnostics:\n" <> diagnostics(diagnostics)

  @doc """
  A source kept under `handle`, its text in a fence of its language.

      iex> Loge.Mcp.Text.file("h", Loge.source(:fake_target, "p."))
      "Handle: h\\n\\n```\\np.\\n```"
  """
  @spec file(String.t(), Loge.Source.t()) :: String.t()
  def file(handle, %Loge.Source{language: id, text: text}) do
    {_label, grammar} = language(id)
    "Handle: #{handle}\n\n" <> fence(text, grammar)
  end

  defp name(%Verdict{name: name, mnemonic: nil}), do: name
  defp name(%Verdict{name: name, mnemonic: mnemonic}), do: "#{name} (#{mnemonic})"

  defp result(%Outcome{output: %Loge.Source{language: id, text: text}}) do
    {label, grammar} = language(id)
    ["Output in #{label}:\n" <> fence(text, grammar)]
  end

  defp result(%Outcome{raw: ""}), do: []
  defp result(%Outcome{raw: raw}), do: ["Raw output:\n" <> fence(raw, nil)]

  defp language(id) do
    case Loge.Registry.language(id) do
      {:ok, language} -> {language.label(), language.editor_language()}
      :error -> {Atom.to_string(id), nil}
    end
  end

  defp view({:text, text, language}), do: fence(text, language)
  defp view({:badge, label, _tone}), do: label

  defp view({:table, columns, rows}),
    do: Enum.map_join([columns, rule(columns) | rows], "\n", &row/1)

  defp view({:models, models}) do
    models
    |> Enum.with_index(1)
    |> Enum.map_join("\n", fn {model, n} -> "Model #{n}: " <> JSON.encode!(Json.value(model)) end)
  end

  defp view({:graph, mermaid}), do: fence(mermaid, "mermaid")
  defp view({:diagnostics, diagnostics}), do: diagnostics(diagnostics)
  defp view({:titled, title, view}), do: "### #{title}\n" <> view(view)

  defp diagnostics(diagnostics), do: Enum.map_join(diagnostics, "\n", &diagnostic/1)

  defp diagnostic(%Diagnostic{range: range} = diagnostic) do
    hint = if diagnostic.hint, do: " " <> diagnostic.hint, else: ""
    "- #{diagnostic.severity} at #{at(range)}: #{diagnostic.message} (#{diagnostic.code})" <> hint
  end

  defp at(%Range{line: line, column: nil}), do: Integer.to_string(line)
  defp at(%Range{line: line, column: column}), do: "#{line}:#{column}"

  defp rule(columns), do: Enum.map(columns, fn _column -> "---" end)

  defp row(cells), do: "| " <> Enum.map_join(cells, " | ", &cell/1) <> " |"

  defp cell(cell) do
    case Json.value(cell) do
      nil -> ""
      text when is_binary(text) -> text |> String.replace("|", "\\|") |> String.replace("\n", " ")
      value -> JSON.encode!(value)
    end
  end

  defp fence(text, language) do
    text = Json.text(text)
    ticks = String.duplicate("`", max(3, longest_run(text) + 1))
    "#{ticks}#{language}\n#{String.trim_trailing(text, "\n")}\n#{ticks}"
  end

  defp longest_run(text) do
    ~r/`+/
    |> Regex.scan(text)
    |> Enum.map(fn [run] -> byte_size(run) end)
    |> Enum.max(fn -> 0 end)
  end
end
