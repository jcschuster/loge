defmodule Loge.MixProject do
  use Mix.Project

  @version "0.1.2"
  @source_url "https://github.com/jcschuster/loge"

  def project do
    [
      app: :loge,
      version: @version,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description:
        "One interface to logic engines: languages, linting and engines that solve, check or translate a source, behind a registry.",
      package: package(),
      docs: docs()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {Loge.Application, []}
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_env), do: ["lib"]

  defp deps do
    [
      {:tptp, "~> 0.3"},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url},
      files: ~w(lib .formatter.exs mix.exs README.md LICENSE)
    ]
  end

  defp docs do
    [
      extras: ~w(README.md LICENSE),
      main: "Loge",
      source_ref: "loge-v#{@version}",
      source_url: @source_url,
      source_url_pattern: "#{@source_url}/blob/loge-v#{@version}/loge/%{path}#L%{line}"
    ]
  end
end
