defmodule Mix.Tasks.Opensentience.Agent do
  use Mix.Task

  @shortdoc "Run the HelloAgent as an OpenSentience Agent"

  @moduledoc """
  Example agent entrypoint.

  This task expects (example-only) env vars:
  - OPENSENTIENCE_SOCKET_PATH
  - OPENSENTIENCE_SESSION_TOKEN
  """

  @impl true
  def run(_args) do
    Mix.Task.run("app.start")

    socket_path = System.fetch_env!("OPENSENTIENCE_SOCKET_PATH")
    session_token = System.fetch_env!("OPENSENTIENCE_SESSION_TOKEN")

    HelloAgent.Agent.run(socket_path: socket_path, session_token: session_token)
  end
end
