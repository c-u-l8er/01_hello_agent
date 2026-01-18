defmodule HelloAgent.Tools do
  @moduledoc false

  def tool_defs(agent_id) do
    [
      %{
        "tool_id" => "#{agent_id}/hello",
        "name" => "hello",
        "description" => "Return a friendly greeting.",
        "input_schema" => %{
          "type" => "object",
          "properties" => %{
            "name" => %{ "type" => "string" }
          },
          "required" => [],
          "additionalProperties" => false
        },
        "output_schema" => %{
          "type" => "object",
          "properties" => %{
            "message" => %{ "type" => "string" }
          },
          "required" => ["message"],
          "additionalProperties" => false
        },
        "side_effects" => false,
        "requires_directive" => false,
        "tags" => ["example", "hello_world"]
      }
    ]
  end

  def handle_call(tool_id, input, agent_id) when is_binary(tool_id) and is_map(input) do
    case tool_id do
      tool when tool == agent_id <> "/hello" ->
        name = Map.get(input, "name")

        message =
          case name do
            nil -> "Hello from #{agent_id}!"
            "" -> "Hello from #{agent_id}!"
            _ -> "Hello, #{name} (from #{agent_id})!"
          end

        {:ok, %{"message" => message}}

      _ ->
        {:error,
         %{
           "code" => "tool.not_found",
           "message" => "Unknown tool_id: #{tool_id}",
           "retryable" => false,
           "where" => "agent.tools"
         }}
    end
  end
end
