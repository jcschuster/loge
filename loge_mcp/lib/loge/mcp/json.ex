defmodule Loge.Mcp.Json do
  @moduledoc """
  Loge's values as JSON terms: maps with string keys, lists, strings, numbers,
  booleans and `nil`, which `JSON.encode!/1` writes. Ids, keys, statuses and other atoms
  become their string forms, the forms `Loge.Registry` and `Loge.Control.cast/2` read
  back. Text from a tool that is not UTF-8 has its invalid bytes replaced.

  A view is an object whose `"type"` names its kind: `"text"`, `"badge"`, `"table"`,
  `"models"`, `"graph"`, `"diagnostics"` or `"titled"`, with the fields of
  `t:Loge.Outcome.view/0` by name.
  """

  alias Loge.{Control, Diagnostic, Outcome, Range, Role, Verdict}

  @typedoc "A value `JSON.encode!/1` writes."
  @type t :: nil | boolean() | number() | String.t() | [t()] | %{String.t() => t()}

  @doc """
  An outcome: its engine, problem, status, views, output and raw output.

      iex> outcome = %Loge.Outcome{status: :satisfiable, problem: :satisfiability, raw: "s SATISFIABLE", engine: :clasp}
      iex> Loge.Mcp.Json.outcome(outcome)["status"]["name"]
      "Satisfiable"
  """
  @spec outcome(Outcome.t()) :: t()
  def outcome(%Outcome{} = outcome) do
    %{
      "engine" => Atom.to_string(outcome.engine),
      "problem" => Atom.to_string(outcome.problem),
      "status" => status(outcome.status, outcome.problem),
      "views" => Enum.map(outcome.views, &view/1),
      "output" => output(outcome.output),
      "raw" => text(outcome.raw)
    }
  end

  @doc """
  A status about a problem of the given kind, as `Loge.Verdict.of/2` describes it, with
  whether it is an answer (`Loge.Status.success?/1`).
  """
  @spec status(Loge.Status.t(), Outcome.problem()) :: t()
  def status(status, problem) do
    verdict = Verdict.of(status, problem)

    %{
      "id" => Atom.to_string(status),
      "name" => verdict.name,
      "mnemonic" => verdict.mnemonic,
      "description" => verdict.description,
      "legend" => verdict.legend,
      "tone" => Atom.to_string(verdict.tone),
      "source" => verdict.source,
      "success" => Loge.Status.success?(status)
    }
  end

  @doc "A view of an outcome."
  @spec view(Outcome.view()) :: t()
  def view({:text, text, language}),
    do: %{"type" => "text", "text" => text(text), "language" => language}

  def view({:badge, label, tone}),
    do: %{"type" => "badge", "label" => label, "tone" => Atom.to_string(tone)}

  def view({:table, columns, rows}),
    do: %{"type" => "table", "columns" => columns, "rows" => value(rows)}

  def view({:models, models}), do: %{"type" => "models", "models" => value(models)}
  def view({:graph, mermaid}), do: %{"type" => "graph", "mermaid" => mermaid}

  def view({:diagnostics, diagnostics}),
    do: %{"type" => "diagnostics", "diagnostics" => Enum.map(diagnostics, &diagnostic/1)}

  def view({:titled, title, view}),
    do: %{"type" => "titled", "title" => title, "view" => view(view)}

  @doc "A diagnostic, its range in `Loge.Range`'s fields."
  @spec diagnostic(Diagnostic.t()) :: t()
  def diagnostic(%Diagnostic{} = diagnostic) do
    %{
      "code" => diagnostic.code,
      "severity" => Atom.to_string(diagnostic.severity),
      "range" => range(diagnostic.range),
      "message" => diagnostic.message,
      "hint" => diagnostic.hint,
      "related" =>
        for(
          {range, message} <- diagnostic.related,
          do: %{"range" => range(range), "message" => message}
        )
    }
  end

  @doc "A language: its id, label, extensions and libraries."
  @spec language(module()) :: t()
  def language(language) do
    %{
      "id" => Atom.to_string(language.id()),
      "label" => language.label(),
      "extensions" => language.extensions(),
      "libraries" => Enum.map(Loge.Registry.libraries_for(language.id()), &library/1)
    }
  end

  @doc """
  An engine: its id, label, the languages it reads, its task, with the target and the
  relation of a translation, its roles and its controls. Settings are not listed: they
  are the server's.
  """
  @spec engine(module()) :: t()
  def engine(engine) do
    Map.merge(
      %{
        "id" => Atom.to_string(engine.id()),
        "label" => engine.label(),
        "languages" => Enum.map(engine.languages(), &Atom.to_string/1),
        "roles" => Enum.map(engine.roles(), &role/1),
        "controls" => Enum.map(engine.controls(), &control/1)
      },
      task(engine.task())
    )
  end

  @doc "A library: its id and label."
  @spec library(module()) :: t()
  def library(library), do: %{"id" => Atom.to_string(library.id()), "label" => library.label()}

  @doc "A source a run produced: its language and text."
  @spec output(Loge.Source.t() | nil) :: t()
  def output(nil), do: nil

  def output(%Loge.Source{language: language, text: text}),
    do: %{"language" => Atom.to_string(language), "text" => text(text)}

  @doc "Text from a tool, its bytes that are not UTF-8 replaced."
  @spec text(binary()) :: String.t()
  def text(text), do: String.replace_invalid(text)

  defp task({:translate, to, preserves}),
    do: %{
      "task" => "translate",
      "to" => Atom.to_string(to),
      "preserves" => Atom.to_string(preserves)
    }

  defp task(task), do: %{"task" => Atom.to_string(task)}

  defp role(%Role{} = role) do
    %{
      "key" => Atom.to_string(role.key),
      "label" => role.label,
      "languages" => Enum.map(role.languages, &Atom.to_string/1),
      "required" => role.required?
    }
  end

  defp control(%Control{} = control) do
    %{
      "key" => Atom.to_string(control.key),
      "type" => Atom.to_string(control.type),
      "label" => control.label,
      "default" => value(control.default),
      "choices" =>
        for choice <- Control.choices(control) do
          %{"value" => value(choice.value), "kinds" => choice.kinds, "tags" => choice.tags}
        end
    }
  end

  defp range(%Range{} = range) do
    %{
      "line" => range.line,
      "column" => range.column,
      "end_line" => range.end_line,
      "end_column" => range.end_column
    }
  end

  @doc """
  A term of a view, such as a table's cell or a model, or a control's value: a string,
  number, boolean or `nil` as it is, an atom as its string form, a list element by
  element, anything else as `inspect/1` writes it.
  """
  @spec value(term()) :: t()
  def value(term) when is_binary(term), do: text(term)
  def value(term) when is_number(term) or is_boolean(term) or is_nil(term), do: term
  def value(term) when is_atom(term), do: Atom.to_string(term)
  def value(term) when is_list(term), do: Enum.map(term, &value/1)
  def value(term), do: inspect(term)
end
