# Socket-backed tests (the TLS and WebSocket test servers) need more than
# ExUnit's 100ms default on a loaded CI runner.
ExUnit.start(assert_receive_timeout: 1_000)
