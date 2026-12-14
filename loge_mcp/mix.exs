defmodule Loge.Mcp.MixProject do
  use Mix.Project

  @version "0.1.1"
  @source_url "https://github.com/jcschuster/loge"

  def project do
    [
      app: :loge_mcp,
      version: @version,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description:
        "The languages and engines registered with Loge as a Model Context Protocol server: tools, resources and completion, over stdio or any transport.",
      package: package(),
      docs: docs()
    ]
  end

  def application do
    [
      extra_applications: [:logger, :crypto],
      mod: {Loge.Mcp.Application, []}
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_env), do: ["lib"]

  defp deps do
    [
      loge_dep(),
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp loge_dep do
    if System.get_env("LOGE_HEX"), do: {:loge, "~> 0.1.2"}, else: {:loge, path: "../loge"}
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
      main: "Loge.Mcp",
      source_ref: "loge_mcp-v#{@version}",
      source_url: @source_url,
      source_url_pattern: "#{@source_url}/blob/loge_mcp-v#{@version}/loge_mcp/%{path}#L%{line}"
    ]
  end
end
