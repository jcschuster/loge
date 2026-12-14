import Config

if config_env() == :test do
  config :loge,
    languages: [Loge.Mcp.Fake.Language, Loge.Mcp.Fake.Target],
    engines: [Loge.Mcp.Fake.Translator, Loge.Mcp.Fake.Solver, Loge.Mcp.Fake.Validator],
    libraries: [Loge.Mcp.Fake.Library]
end
