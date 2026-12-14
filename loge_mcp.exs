packages = ~w(loge_mcp loge_tptp loge_dimacs loge_asp loge_prolog loge_egglog loge_smtlib)a
stdout = Process.group_leader()

Process.group_leader(self(), Process.whereis(:standard_error))
Mix.install(for package <- packages, do: {package, path: Path.join(__DIR__, "#{package}")})
Process.group_leader(self(), stdout)

Loge.Mcp.Stdio.serve()
