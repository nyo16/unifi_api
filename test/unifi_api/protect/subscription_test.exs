defmodule UnifiApi.Protect.SubscriptionTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Protect.Subscription
  alias UnifiApi.TestWSServer, as: WS

  # Undecodable-frame drops are logged at :debug.
  @moduletag :capture_log

  @fast_backoff {10, 20}

  defp client(port, opts \\ []) do
    UnifiApi.new(Keyword.merge([base_url: "http://127.0.0.1:#{port}", api_key: "test-key"], opts))
  end

  defp start_sub(port, opts \\ []) do
    {client_opts, opts} = Keyword.pop(opts, :client_opts, [])

    opts =
      Keyword.merge(
        [
          client: client(port, client_opts),
          topic: :devices,
          subscriber: self(),
          backoff: @fast_backoff
        ],
        opts
      )

    pid = start_supervised!({Subscription, opts})
    Process.monitor(pid)
    pid
  end

  # Starts a subscription and waits until the upgrade completed.
  defp connected_sub(opts \\ []) do
    port = WS.start()
    sub = start_sub(port, opts)
    assert_receive {:ws_request, handler, _request}
    assert_receive {:unifi_protect, ^sub, :connected}
    {sub, handler}
  end

  describe "upgrade request" do
    test ":devices hits /v1/subscribe/devices with the x-api-key header" do
      port = WS.start()
      sub = start_sub(port, topic: :devices)

      assert_receive {:ws_request, _handler, request}
      assert request.path == "/proxy/protect/integration/v1/subscribe/devices"
      assert request.query == nil
      assert request.headers["x-api-key"] == "test-key"
      assert request.headers["upgrade"] =~ ~r/websocket/i
      assert_receive {:unifi_protect, ^sub, :connected}
    end

    test ":events hits /v1/subscribe/events" do
      port = WS.start()
      sub = start_sub(port, topic: :events)

      assert_receive {:ws_request, _handler, request}
      assert request.path == "/proxy/protect/integration/v1/subscribe/events"
      assert request.query == nil
      assert request.headers["x-api-key"] == "test-key"
      assert_receive {:unifi_protect, ^sub, :connected}
    end

    test "{:updates, keys} sends one comma-joined, de-duplicated modelKeys param" do
      port = WS.start()
      sub = start_sub(port, topic: {:updates, ["camera", "event", "camera", "aiPort"]})

      assert_receive {:ws_request, _handler, request}
      assert request.path == "/proxy/protect/integration/v1/subscribe/updates"
      assert request.query == "modelKeys=camera,event,aiPort"
      assert request.headers["x-api-key"] == "test-key"
      assert_receive {:unifi_protect, ^sub, :connected}
    end

    test "honours the client's controller style and base_url path" do
      port = WS.start()

      start_sub(port,
        topic: :events,
        client:
          UnifiApi.new(
            base_url: "http://127.0.0.1:#{port}/unifi/",
            api_key: "test-key",
            style: :cloud_key
          )
      )

      assert_receive {:ws_request, _handler, request}
      assert request.path == "/unifi/integration/v1/subscribe/events"
    end

    test "a hand-built client carrying x-api-key as a plain header works" do
      port = WS.start()

      start_sub(port,
        client: Req.new(base_url: "http://127.0.0.1:#{port}", headers: [{"x-api-key", "raw-key"}])
      )

      assert_receive {:ws_request, _handler, request}
      assert request.headers["x-api-key"] == "raw-key"
    end
  end

  describe "messages" do
    test "delivers each JSON text frame as a decoded map" do
      {sub, handler} = connected_sub()

      WS.send_text(handler, ~s({"type":"add","item":{"id":"e1","modelKey":"event"}}))
      WS.send_text(handler, ~s({"type":"remove","item":{"id":"c1","modelKey":"camera"}}))

      assert_receive {:unifi_protect, ^sub,
                      %{"type" => "add", "item" => %{"id" => "e1", "modelKey" => "event"}}}

      assert_receive {:unifi_protect, ^sub, %{"type" => "remove", "item" => %{"id" => "c1"}}}
    end

    test "drops undecodable and non-object frames without crashing" do
      {sub, handler} = connected_sub()

      WS.send_text(handler, "not json{")
      WS.send_text(handler, "[1,2,3]")
      WS.send_text(handler, ~s({"type":"update","item":{"id":"x"}}))

      # Frames are processed in order, so once the valid one is delivered
      # the two bad ones have already been dropped.
      assert_receive {:unifi_protect, ^sub, %{"type" => "update"}}
      refute_received {:unifi_protect, ^sub, _}
      assert Process.alive?(sub)
    end

    test "answers a server ping with a pong carrying the same payload" do
      {_sub, handler} = connected_sub()

      WS.send_ping(handler, "heartbeat")

      assert_receive {:ws_frame, ^handler, {:pong, "heartbeat"}}
    end
  end

  describe "disconnect and reconnect" do
    test "a server close frame is acknowledged, reported, then reconnected" do
      {sub, handler} = connected_sub()

      WS.send_close(handler, 1001, "going away")

      assert_receive {:ws_frame, ^handler, {:close, 1001, ""}}
      assert_receive {:unifi_protect, ^sub, {:disconnected, {:remote_close, 1001, "going away"}}}
      assert_receive {:ws_request, new_handler, _request}
      assert new_handler != handler
      assert_receive {:unifi_protect, ^sub, :connected}

      # The new connection is live.
      WS.send_text(new_handler, ~s({"type":"add","item":{}}))
      assert_receive {:unifi_protect, ^sub, %{"type" => "add"}}
    end

    test "an abrupt TCP close is reported as a TransportError and reconnected" do
      {sub, handler} = connected_sub()

      WS.close(handler)

      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.TransportError{reason: :closed, original: nil}}}

      assert_receive {:ws_request, _new_handler, _request}
      assert_receive {:unifi_protect, ^sub, :connected}
    end

    test "with reconnect: false the process stops with {:shutdown, reason}" do
      {sub, handler} = connected_sub(reconnect: false)

      WS.send_close(handler, 1000)

      assert_receive {:unifi_protect, ^sub, {:disconnected, {:remote_close, 1000, ""}}}
      assert_receive {:DOWN, _ref, :process, ^sub, {:shutdown, {:remote_close, 1000, ""}}}
      refute_received {:ws_request, _, _}
    end

    test "a refused connection is retried" do
      {:ok, listen} = :gen_tcp.listen(0, ip: {127, 0, 0, 1})
      {:ok, port} = :inet.port(listen)
      :gen_tcp.close(listen)

      sub = start_sub(port)

      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.TransportError{reason: :econnrefused}}}

      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.TransportError{reason: :econnrefused}}}

      assert Process.alive?(sub)
    end

    test "a non-auth upgrade failure is reported as ApiError and retried" do
      port = WS.start(status: 404)
      sub = start_sub(port)

      assert_receive {:ws_request, _handler, _request}

      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.ApiError{status: 404, body_preview: preview}}}

      assert preview =~ "status 404"
      assert_receive {:ws_request, _handler, _request}
    end
  end

  describe "authentication failures are permanent" do
    test "401 on the upgrade stops with an AuthError and never retries" do
      port = WS.start(status: 401)
      sub = start_sub(port)

      assert_receive {:ws_request, _handler, _request}

      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.AuthError{status: 401, reason: :unauthorized}}}

      assert_receive {:DOWN, _ref, :process, ^sub,
                      {:shutdown, %UnifiApi.AuthError{status: 401, reason: :unauthorized}}}

      # Backoff is 10–20ms, so a retry loop would have reconnected by now.
      refute_receive {:ws_request, _handler, _request}, 200
    end

    test "403 on the upgrade stops with a forbidden AuthError" do
      port = WS.start(status: 403)
      sub = start_sub(port)

      assert_receive {:DOWN, _ref, :process, ^sub,
                      {:shutdown, %UnifiApi.AuthError{status: 403, reason: :forbidden}}}

      assert_received {:unifi_protect, ^sub, {:disconnected, %UnifiApi.AuthError{status: 403}}}
    end
  end

  describe "lifecycle" do
    test "stops normally when the subscriber exits" do
      port = WS.start()
      subscriber = spawn(fn -> Process.sleep(:infinity) end)
      sub = start_sub(port, subscriber: subscriber)
      assert_receive {:ws_request, _handler, _request}

      Process.exit(subscriber, :kill)

      assert_receive {:DOWN, _ref, :process, ^sub, :normal}
    end

    test "stop/1 closes the WebSocket with a 1000 close frame" do
      {sub, handler} = connected_sub()

      assert :ok = Subscription.stop(sub)

      assert_receive {:ws_frame, ^handler, {:close, 1000, ""}}
      assert_receive {:DOWN, _ref, :process, ^sub, :normal}
    end

    test "the subscriber defaults to the caller of start_link/1" do
      port = WS.start()

      {:ok, sub} =
        Subscription.start_link(client: client(port), topic: :events, backoff: @fast_backoff)

      assert_receive {:unifi_protect, ^sub, :connected}
      assert :ok = Subscription.stop(sub)
    end

    test "child_spec/1 is transient and keyed by :name" do
      assert %{id: :protect_events, restart: :transient} =
               Subscription.child_spec(name: :protect_events, client: client(1), topic: :events)

      assert %{id: Subscription} = Subscription.child_spec(client: client(1), topic: :events)
    end

    test "the API key is redacted from :sys.get_status/1" do
      {sub, _handler} = connected_sub()

      refute inspect(:sys.get_status(sub)) =~ "test-key"
    end
  end

  describe "option validation" do
    test "rejects unknown topics and model keys" do
      for topic <- [
            :cameras,
            {:updates, []},
            {:updates, ["camera", "doorbell"]},
            {:updates, "camera"}
          ] do
        assert_raise ArgumentError, fn ->
          Subscription.start_link(client: client(1), topic: topic)
        end
      end
    end

    test "accepts every model key the spec allows" do
      keys =
        ~w(nvr camera chime light viewer speaker bridge sensor siren fob relay
           aiProcessor aiPort linkStation event externalArmProfile)

      port = WS.start()
      start_sub(port, topic: {:updates, keys})

      assert_receive {:ws_request, _handler, request}
      assert request.query == "modelKeys=" <> Enum.join(keys, ",")
    end

    test "requires :client and :topic" do
      assert_raise ArgumentError, ~r/:client/, fn -> Subscription.start_link(topic: :events) end
      assert_raise ArgumentError, ~r/:topic/, fn -> Subscription.start_link(client: client(1)) end
    end

    test "requires an x-api-key on the client" do
      assert_raise ArgumentError, ~r/x-api-key/, fn ->
        Subscription.start_link(client: Req.new(base_url: "http://127.0.0.1:1"), topic: :events)
      end
    end

    test "a consumer-owned Finch pool on https requires explicit :transport_opts" do
      client = UnifiApi.new(base_url: "https://127.0.0.1:1", api_key: "k", finch: MyApp.Finch)

      assert_raise ArgumentError, ~r/:transport_opts/, fn ->
        Subscription.start_link(client: client, topic: :events)
      end
    end
  end

  # Real TLS handshakes: the WebSocket must reuse the client's pinning
  # `verify_fun`, not Mint's defaults and never `verify: :verify_none`.
  describe "TLS certificate pinning" do
    alias UnifiApi.TestTLSServer, as: TLS

    defp pinned_sub(port, fingerprints) do
      start_supervised!(
        {Subscription,
         client:
           UnifiApi.new(
             base_url: "https://localhost:#{port}",
             api_key: "k",
             cert_fingerprints: fingerprints
           ),
         topic: :events,
         subscriber: self(),
         reconnect: false,
         connect_timeout: 500}
      )
    end

    test "a certificate that does not match the pin is rejected" do
      port = TLS.start("selfsigned.pem", "selfsigned.key.pem")
      sub = pinned_sub(port, [String.duplicate("ab", 32)])

      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.TransportError{reason: {:tls_alert, _}}}},
                     2_000
    end

    test "the pinned certificate completes the handshake" do
      port = TLS.start("selfsigned.pem", "selfsigned.key.pem")
      sub = pinned_sub(port, [TLS.fingerprint_hex("selfsigned.pem")])

      # The fixture server speaks TLS but never answers the upgrade, so a
      # successful handshake surfaces as the upgrade timing out.
      assert_receive {:unifi_protect, ^sub,
                      {:disconnected, %UnifiApi.TransportError{reason: :timeout}}},
                     2_000
    end
  end
end
