defmodule Loge.Turtle.MixProject do
  use Mix.Project

  @version "0.1.1"
  @source_url "https://github.com/jcschuster/loge"

  def project do
    [
      app: :loge_turtle,
      version: @version,
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: docs()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {Loge.Turtle.Application, []}
    ]
  end

  defp deps do
    [
      loge_dep(),
      {:rudof_elixir, github: "davfuenmayor/rudof_elixir", ref: "b9f5f4f"},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp loge_dep do
    if System.get_env("LOGE_HEX"), do: {:loge, "~> 0.1.1"}, else: {:loge, path: "../loge"}
  end

  defp docs do
    [
      main: "Loge.Turtle",
      source_ref: "loge_turtle-v#{@version}",
      source_url: @source_url,
      source_url_pattern:
        "#{@source_url}/blob/loge_turtle-v#{@version}/loge_turtle/%{path}#L%{line}"
    ]
  end
end
