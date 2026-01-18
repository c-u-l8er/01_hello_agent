# Run with: mix run core_stub.exs

alias HelloAgent.Protocol

socket_path = "/tmp/opensentience_example_hello_agent.sock"
File.rm(socket_path)

{:ok, listener} =
  :gen_tcp.listen(0,
    [:binary, packet: 0, active: false, reuseaddr: true, ifaddr: {:local, String.to_charlist(socket_path)}]
  )

token = :crypto.strong_rand_bytes(24) |> Base.url_encode64(padding: false)

IO.puts("\nCore stub listening on #{socket_path}")
IO.puts("Session token (do not log this in real systems): #{token}")
IO.puts("\nIn another terminal, run:\n")
IO.puts("OPENSENTIENCE_SOCKET_PATH=#{socket_path} OPENSENTIENCE_SESSION_TOKEN=#{token} mix opensentience.agent")
IO.puts("")

{:ok, socket} = :gen_tcp.accept(listener)

hello = Protocol.recv_message!(socket)
IO.puts("\n<- agent says: #{hello["type"]}")

agent_id = get_in(hello, ["payload", "agent_id"]) || "(missing agent_id)"

Protocol.send_message!(
  socket,
  Protocol.reply_envelope(hello, "core.welcome", %{
    "accepted_version" => 1,
    "session_id" => "stub_session:" <> HelloAgent.UUID.v4(),
    "heartbeat_interval_ms" => 5_000,
    "max_frame_bytes" => 4_194_304,
    "server" => %{"core_version" => "stub", "instance_id" => "stub"}
  })
)

register = Protocol.recv_message!(socket)
IO.puts("<- agent says: #{register["type"]}")

tools = get_in(register, ["payload", "tools"]) || []
registered_tool_ids = Enum.map(tools, & &1["tool_id"]) |> Enum.reject(&is_nil/1)

Protocol.send_message!(
  socket,
  Protocol.reply_envelope(register, "core.tools.registered", %{
    "registered" => registered_tool_ids,
    "rejected" => []
  })
)

call_id = HelloAgent.UUID.v4()

Protocol.send_message!(
  socket,
  Protocol.envelope(
    "core.tool.call",
    %{
      "call_id" => call_id,
      "tool_id" => "#{agent_id}/hello",
      "input" => %{"name" => "World"},
      "timeout_ms" => 30_000
    },
    %{
      "request_id" => "stub_request:" <> HelloAgent.UUID.v4(),
      "correlation_id" => "stub_chat_session:hello"
    }
  )
)

result = Protocol.recv_message!(socket)
IO.puts("\n<- agent says: #{result["type"]}")
IO.inspect(result, label: "Result")

:gen_tcp.close(socket)
:gen_tcp.close(listener)
