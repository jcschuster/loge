defmodule Loge.McpTest do
  use ExUnit.Case, async: true

  import Loge.Mcp.Messages

  describe "requests" do
    test "every result is complete and names the server" do
      assert {:reply, %{"jsonrpc" => "2.0", "id" => 7, "result" => result}} =
               handle(request("tools/list", %{}, 7))

      assert result["resultType"] == "complete"

      assert %{"name" => "loge", "version" => version} =
               result["_meta"]["io.modelcontextprotocol/serverInfo"]

      assert version == to_string(Application.spec(:loge_mcp, :vsn))
    end

    test "server/discover names the version, the capabilities and how to use the server" do
      result = result(request("server/discover"))

      assert result["supportedVersions"] == ["2026-07-28"]

      assert result["capabilities"] == %{
               "tools" => %{},
               "resources" => %{},
               "completions" => %{}
             }

      assert result["instructions"] =~ "Fake, Fake target"
      assert %{"ttlMs" => ttl, "cacheScope" => "public"} = result
      assert ttl > 0
    end

    test "a request without the protocol fields in _meta is malformed" do
      message = %{"jsonrpc" => "2.0", "id" => 1, "method" => "tools/list"}

      assert {:reply, %{"id" => 1, "error" => %{"code" => -32602, "message" => message}}} =
               handle(message)

      assert message =~ "io.modelcontextprotocol/protocolVersion"

      without_capabilities =
        put_in(
          request("tools/list"),
          ["params", "_meta"],
          %{"io.modelcontextprotocol/protocolVersion" => "2026-07-28"}
        )

      assert {:reply, %{"error" => %{"code" => -32602, "message" => message}}} =
               handle(without_capabilities)

      assert message =~ "io.modelcontextprotocol/clientCapabilities"
    end

    test "a version the server does not speak is refused with the versions it speaks" do
      message =
        put_in(
          request("tools/list"),
          ["params", "_meta", "io.modelcontextprotocol/protocolVersion"],
          "2025-11-25"
        )

      assert {:reply, %{"error" => %{"code" => -32022, "data" => data}}} = handle(message)
      assert data == %{"supported" => ["2026-07-28"], "requested" => "2025-11-25"}
    end

    test "initialize, the handshake of earlier versions, names the version the server speaks" do
      message = %{
        "jsonrpc" => "2.0",
        "id" => 0,
        "method" => "initialize",
        "params" => %{"protocolVersion" => "2025-06-18", "capabilities" => %{}}
      }

      assert {:reply, %{"id" => 0, "error" => %{"code" => -32022, "message" => text} = error}} =
               handle(message)

      assert text =~ "2026-07-28"
      assert error["data"] == %{"supported" => ["2026-07-28"], "requested" => "2025-06-18"}
    end

    test "an unknown method is not found" do
      assert {:reply, %{"error" => %{"code" => -32601}}} = handle(request("prompts/list"))
    end

    test "a message that is no request is invalid" do
      for message <- [[], %{"id" => 1}, %{"jsonrpc" => "2.0", "id" => nil, "method" => "x"}] do
        assert {:reply, response} = handle(message)
        assert response["error"]["code"] == -32600
        refute Map.has_key?(response, "id")
      end
    end

    test "a notification gets no reply" do
      assert :noreply =
               handle(%{
                 "jsonrpc" => "2.0",
                 "method" => "notifications/cancelled",
                 "params" => %{"requestId" => 1}
               })
    end

    test "a cursor the server never gave is invalid" do
      assert {:reply, %{"error" => %{"code" => -32602}}} =
               handle(request("tools/list", %{"cursor" => "x"}))
    end

    test "parse_error/0 is the reply to text that is no JSON" do
      assert %{"jsonrpc" => "2.0", "error" => %{"code" => -32700}} = Loge.Mcp.parse_error()
    end
  end

  describe "tools/list" do
    test "lists the tools in a fixed order, cacheable by anyone" do
      result = result(request("tools/list"))

      assert Enum.map(result["tools"], & &1["name"]) ==
               ["catalogue", "source", "run", "search_library", "read_library"]

      assert result["cacheScope"] == "public"

      for tool <- result["tools"] do
        assert %{"type" => "object"} = tool["inputSchema"]
        assert is_binary(tool["description"])
        assert is_map(tool["annotations"])
      end
    end

    test "the run tool names the registered engines" do
      [run] = for %{"name" => "run"} = tool <- result(request("tools/list"))["tools"], do: tool

      assert run["inputSchema"]["properties"]["engine"]["enum"] ==
               ["fake_translator", "fake_solver", "fake_validator"]

      assert run["inputSchema"]["required"] == ["engine", "input"]
    end
  end

  describe "tools/call" do
    test "an unknown tool is invalid" do
      assert {:reply, %{"error" => %{"code" => -32602, "message" => message}}} =
               handle(call("prove", %{}))

      assert message =~ "prove"
    end

    test "arguments that are not an object are a tool error" do
      assert %{"isError" => true} =
               result(request("tools/call", %{"name" => "run", "arguments" => [1]}))
    end
  end

  describe "resources" do
    test "lists none, and the templates of handles and library files" do
      assert %{"resources" => [], "cacheScope" => "public"} = result(request("resources/list"))

      assert %{"resourceTemplates" => templates} = result(request("resources/templates/list"))

      assert Enum.map(templates, & &1["uriTemplate"]) == [
               "loge://handles/{handle}",
               "loge://libraries/{library}/{+name}"
             ]
    end

    test "reads what a handle holds" do
      %{"handle" => handle} = tool("source", %{"language" => "fake", "text" => "p."})
      uri = "loge://handles/" <> handle

      assert %{"contents" => [%{"uri" => ^uri, "text" => "p.", "mimeType" => "text/plain"}]} =
               result(request("resources/read", %{"uri" => uri}))
    end

    test "reads a library file by the name an include uses" do
      uri = "loge://libraries/fake_library/Problems/A+1.p"

      assert %{"contents" => [%{"uri" => ^uri, "text" => "from(Problems/A+1.p)."}]} =
               result(request("resources/read", %{"uri" => uri}))
    end

    test "a resource that does not exist is invalid" do
      for uri <- [
            "loge://handles/none",
            "loge://libraries/none/a",
            "loge://libraries/fake_library/Axioms/C+0.ax",
            "file:///etc/passwd"
          ] do
        assert {:reply, %{"error" => %{"code" => -32602, "data" => %{"uri" => ^uri}}}} =
                 handle(request("resources/read", %{"uri" => uri}))
      end
    end
  end

  describe "completion/complete" do
    @template %{"type" => "ref/resource", "uri" => "loge://libraries/{library}/{+name}"}

    defp complete(argument, value, context \\ %{}) do
      result(
        request("completion/complete", %{
          "ref" => @template,
          "argument" => %{"name" => argument, "value" => value},
          "context" => %{"arguments" => context}
        })
      )["completion"]
    end

    test "completes the library of a file" do
      assert %{"values" => ["fake_library"]} = complete("library", "fa")
      assert %{"values" => []} = complete("library", "x")
    end

    test "completes the name of a file by the library's search" do
      assert %{"values" => ["Problems/A+1.p", "Problems/B+1.p"], "hasMore" => false} =
               complete("name", "beta", %{"library" => "fake_library"})

      assert %{"values" => []} = complete("name", "beta")
    end

    test "a prompt is not completed, as the server has none" do
      assert {:reply, %{"error" => %{"code" => -32602}}} =
               handle(
                 request("completion/complete", %{
                   "ref" => %{"type" => "ref/prompt", "name" => "x"},
                   "argument" => %{"name" => "a", "value" => ""}
                 })
               )
    end
  end
end
