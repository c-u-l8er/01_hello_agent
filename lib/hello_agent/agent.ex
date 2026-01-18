defmodule HelloAgent.Agent do
  @moduledoc false

  alias HelloAgent.{Manifest, Protocol, Tools}

  def run(opts) when is_list(opts) do
    socket_path = Keyword.fetch!(opts, :socket_path)
    session_token = Keyword.fetch!(opts, :session_token)

    manifest = Manifest.load!()
    agent_id = Manifest.agent_id!(manifest)
    agent_version = Manifest.agent_version!(manifest)
    capabilities = Manifest.capabilities(manifest)

    socket = Protocol.connect_uds!(socket_path)

    Protocol.send_message!(
      socket,
      Protocol.envelope("agent.hello", %{
        "session_token" => session_token,
        "agent_id" => agent_id,
        "agent_version" => agent_version,
        "protocol" => %{
          "supported_versions" => [1],
          "capabilities" => capabilities
        },
        "sdk" => %{"name" => "example_inline", "version" => "0.1.0"}
      })
    )

    welcome = Protocol.recv_message!(socket)

    if Map.get(welcome, "type") != "core.welcome" do
      raise "expected core.welcome, got: #{inspect(welcome)}"
    end

    if Map.has_key?(welcome, "error") do
      raise "core rejected handshake: #{inspect(welcome["error"])}"
    end

    Protocol.send_message!(
      socket,
      Protocol.envelope("agent.tools.register", %{
        "tools" => Tools.tool_defs(agent_id),
        "replace" => true
      })
    )

    registered = Protocol.recv_message!(socket)

    if Map.get(registered, "type") != "core.tools.registered" do
      raise "expected core.tools.registered, got: #{inspect(registered)}"
    end

    loop(socket, %{agent_id: agent_id})
  end

  defp loop(socket, state) do
    case Protocol.recv_message(socket) do
      {:ok, msg} ->
        case Map.get(msg, "type") do
          "core.tool.call" ->
            handle_tool_call(socket, msg, state)
            loop(socket, state)

          other ->
            # In a real agent you might log unknown message types to stderr.
            _ = other
            loop(socket, state)
        end

      :closed ->
        # Core closed the socket; exit cleanly.
        :ok

      {:error, reason} ->
        raise "recv failed: #{inspect(reason)}"
    end
  end

  defp handle_tool_call(socket, msg, state) do
    agent_id = state.agent_id

    payload = Map.fetch!(msg, "payload")
    call_id = Map.fetch!(payload, "call_id")
    tool_id = Map.fetch!(payload, "tool_id")
    input = Map.get(payload, "input", %{})

    started_at = Protocol.now_rfc3339()

    {status, output, err} =
      case Tools.handle_call(tool_id, input, agent_id) do
        {:ok, out} -> {"succeeded", out, nil}
        {:error, error_obj} -> {"failed", nil, error_obj}
      end

    finished_at = Protocol.now_rfc3339()

    result_payload =
      %{
        "call_id" => call_id,
        "status" => status,
        "started_at" => started_at,
        "finished_at" => finished_at
      }
      |> maybe_put("output", output)
      |> maybe_put("error", err)

    Protocol.send_message!(socket, Protocol.reply_envelope(msg, "agent.tool.result", result_payload))
  end



  defp maybe_put(map, _k, nil), do: map
  defp maybe_put(map, k, v), do: Map.put(map, k, v)
end
