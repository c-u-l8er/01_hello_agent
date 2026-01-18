# 01 — Hello Agent (Example)

This is the smallest “realistic” OpenSentience Agent project:
- has `opensentience.agent.json`
- exposes one tool
- speaks the **OpenSentience Runtime Protocol v1** over a Unix domain socket using **4-byte big-endian length-prefixed JSON frames**

## What it implements

- `agent.hello` → waits for `core.welcome`
- `agent.tools.register` → waits for `core.tools.registered`
- handles `core.tool.call` for:
  - `com.example.hello_agent/hello`

## Local protocol test (with the bundled core stub)

In one terminal:

```/dev/null#L1-2
mix deps.get
mix run core_stub.exs
```

In another terminal:

```/dev/null#L1-2
mix deps.get
mix opensentience.agent
```

The stub will:
1) accept the agent connection
2) perform the handshake
3) call the `hello` tool once

## Environment variables used by this example

These names are **example-only** (the runtime protocol spec intentionally doesn’t standardize them yet):

- `OPENSENTIENCE_SOCKET_PATH` (required)
- `OPENSENTIENCE_SESSION_TOKEN` (required)

`core_stub.exs` sets these when it prints the suggested command to run.
