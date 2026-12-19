defmodule UnifiApi.Protect.Subscription do
  @moduledoc """
  Live Protect WebSocket subscription.

  Covers the Protect integration API's WebSocket endpoints (under the
  client's `:protect` prefix, `"/proxy/protect/integration"` by default):

    * `GET /v1/subscribe/devices` — changes to Protect-managed hardware.
    * `GET /v1/subscribe/events` — Protect events (creations and updates).
    * `GET /v1/subscribe/updates?modelKeys=...` — changes to the selected
      model types.

  One process owns one WebSocket connection. It authenticates the upgrade
  request with the client's `x-api-key`, decodes every JSON text frame and
  forwards it to a single subscriber process, answers server pings, and
  reconnects with jittered exponential backoff when the connection drops.

  ## Topics

    * `:devices` — `/v1/subscribe/devices`.
    * `:events` — `/v1/subscribe/events`.
    * `{:updates, model_keys}` — `/v1/subscribe/updates`, where
      `model_keys` is a non-empty list drawn from `"nvr"`, `"camera"`,
      `"chime"`, `"light"`, `"viewer"`, `"speaker"`, `"bridge"`, `"sensor"`,
      `"siren"`, `"fob"`, `"relay"`, `"aiProcessor"`, `"aiPort"`,
      `"linkStation"`, `"event"` and `"externalArmProfile"`. They are sent
      as one comma-joined `modelKeys` query parameter (duplicates removed).
      Any other key raises `ArgumentError` from `start_link/1`.

  ## Message contract

  Every message is sent to the subscriber as
  `{:unifi_protect, subscription_pid, payload}`, where `payload` is one of:

    * `map()` — one JSON-decoded text frame, exactly as the controller sent
      it, e.g. `%{"type" => "add" | "update" | "remove", "item" => %{...}}`.
      Frames that are not valid JSON objects, and binary frames, are logged
      at `:debug` and dropped; they never crash the subscription.
    * `:connected` — the WebSocket upgrade succeeded. Sent again after every
      successful reconnect, so it is the right place to re-sync state that
      may have changed while disconnected (messages are not replayed).
    * `{:disconnected, reason}` — a connection attempt failed or an
      established connection was lost. `reason` is one of:
      * `{:remote_close, code, reason_text}` — the controller sent a close
        frame.
      * `%UnifiApi.TransportError{}` — the socket closed (`reason: :closed`),
        the TCP/TLS connection failed (e.g. `reason: :econnrefused` or
        `{:tls_alert, _}`), the upgrade did not answer within
        `:connect_timeout` (`reason: :timeout`), or the WebSocket protocol
        was violated. `:original` is always `nil`: transport internals are
        not exposed.
      * `%UnifiApi.ApiError{}` — the upgrade was answered with a non-101
        status other than 401/403 (e.g. 404 for a wrong prefix).
      * `%UnifiApi.AuthError{}` — the upgrade was answered with 401/403.
        This is permanent: the process stops with
        `{:shutdown, %UnifiApi.AuthError{}}` right after this message and
        does **not** retry, so a bad or under-privileged key cannot spin a
        reconnect loop.

  ## Lifecycle

    * The process connects asynchronously: `start_link/1` returns as soon as
      the options are validated, and `:connected` (or `{:disconnected, _}`)
      follows.
    * After a failure it reconnects after a jittered exponential delay
      (`:backoff`, default 1s doubling to a 30s cap; the delay resets after a
      successful upgrade). With `reconnect: false` it instead stops with
      `{:shutdown, reason}` after sending `{:disconnected, reason}`.
    * It monitors the subscriber and stops with reason `:normal` when the
      subscriber exits. `stop/1` stops it explicitly, sending a close frame
      first when connected.
    * `child_spec/1` uses `restart: :transient`: a subscriber exit or
      `stop/1` (`:normal`), an auth failure or a `reconnect: false` failure
      (`{:shutdown, _}`) are not restarted by a supervisor.

  ## TLS

  The WebSocket uses the **same** transport options as the client's HTTP
  pool (`client.options[:finch][:conn_opts][:transport_opts]`), so
  `:verify_ssl` and `:cert_fingerprints` (including the pinning
  `verify_fun` and its hostname check) apply identically to it.

  A client built with `finch: MyApp.Finch` (a consumer-owned pool) carries
  no transport options this module can see. For an `https` controller,
  `start_link/1` then **requires** an explicit `:transport_opts` (e.g. the
  same list you configured on that pool) and raises `ArgumentError`
  without it, rather than guessing at a TLS configuration. A hand-built
  `Req.new/1` client without pool options connects with Mint's defaults
  (`verify: :verify_peer` against the OS trust store). There is never a
  silent fallback to `verify: :verify_none`.

  ## Example

  Start the subscription from the process that consumes it, so the default
  `:subscriber` (the caller of `start_link/1`) is the consumer and both
  share a lifetime:

      defmodule MyApp.ProtectWatcher do
        use GenServer

        alias UnifiApi.Protect.Subscription

        def start_link(client), do: GenServer.start_link(__MODULE__, client, name: __MODULE__)

        @impl true
        def init(client) do
          {:ok, sub} =
            Subscription.start_link(client: client, topic: {:updates, ["camera", "event"]})

          {:ok, %{sub: sub}}
        end

        @impl true
        def handle_info({:unifi_protect, sub, :connected}, %{sub: sub} = state) do
          # (Re)connected: refresh anything that may have changed meanwhile.
          {:noreply, state}
        end

        def handle_info({:unifi_protect, sub, {:disconnected, _reason}}, %{sub: sub} = state) do
          {:noreply, state}
        end

        def handle_info({:unifi_protect, sub, %{"type" => type, "item" => item}}, %{sub: sub} = state) do
          IO.inspect({type, item["modelKey"], item["id"]})
          {:noreply, state}
        end
      end

      children = [
        {MyApp.ProtectWatcher,
         UnifiApi.new(base_url: "https://192.168.1.1", api_key: System.fetch_env!("UNIFI_API_KEY"))}
      ]

      Supervisor.start_link(children, strategy: :one_for_one)

  The two processes are linked, so a permanent failure (a rejected key
  stops the subscription with `{:shutdown, %UnifiApi.AuthError{}}`) also
  takes the watcher down and its supervisor's restart intensity bounds the
  retries. Trap exits in the watcher to handle that differently.

  To supervise the subscription directly, pass an explicit `:subscriber`
  pid — under a supervisor the default would be the supervisor itself:

      {UnifiApi.Protect.Subscription, client: client, topic: :events, subscriber: pid}

  The process state holds the `x-api-key` header; `format_status/1` redacts
  it from `:sys.get_status/1` and crash reports.
  """

  use GenServer

  require Logger

  alias UnifiApi.Client

  @model_keys ~w(nvr camera chime light viewer speaker bridge sensor siren fob relay
                 aiProcessor aiPort linkStation event externalArmProfile)

  @default_connect_timeout 5_000
  @default_backoff {1_000, 30_000}

  # Past this exponent the doubled delay is far beyond any sane cap; stop
  # growing the integer instead of computing 2^attempt forever.
  @max_backoff_exponent 30

  @typedoc "Allowed `modelKeys` for the `{:updates, model_keys}` topic."
  @type model_key :: String.t()

  @typedoc "Subscription topic."
  @type topic :: :devices | :events | {:updates, [model_key(), ...]}

  @typedoc "Reason carried by `{:disconnected, reason}`."
  @type disconnect_reason ::
          {:remote_close, non_neg_integer() | nil, binary() | nil}
          | UnifiApi.TransportError.t()
          | UnifiApi.ApiError.t()
          | UnifiApi.AuthError.t()

  @typedoc "Payload of a `{:unifi_protect, pid, payload}` message."
  @type message :: map() | :connected | {:disconnected, disconnect_reason()}

  @typedoc """
  Options accepted by `start_link/1`.

    * `:client` — `Req.Request.t()` from `UnifiApi.new/1`. **Required.**
    * `:topic` — `t:topic/0`. **Required.**
    * `:subscriber` — pid receiving messages. Defaults to the caller of
      `start_link/1`.
    * `:name` — process name (any GenServer name).
    * `:transport_opts` — Mint/`:ssl` transport options, replacing the
      client's. Required for an `https` client built with `finch: name`.
    * `:connect_timeout` — ms allowed for the TCP/TLS connect and, again,
      for the upgrade response. Default `#{@default_connect_timeout}`.
    * `:reconnect` — reconnect after failures. Default `true`.
    * `:backoff` — `{initial_ms, max_ms}` reconnect delay bounds. Default
      `#{inspect(@default_backoff)}`. Each delay is jittered into
      `[d/2, d]`.
  """
  @type option ::
          {:client, Req.Request.t()}
          | {:topic, topic()}
          | {:subscriber, pid()}
          | {:name, GenServer.name()}
          | {:transport_opts, keyword()}
          | {:connect_timeout, pos_integer()}
          | {:reconnect, boolean()}
          | {:backoff, {pos_integer(), pos_integer()}}

  @doc """
  Returns a child specification with `restart: :transient`.

  The child id is the `:name` option when given, so several named
  subscriptions can live under one supervisor.
  """
  @spec child_spec([option()]) :: Supervisor.child_spec()
  def child_spec(opts) do
    %{
      id: Keyword.get(opts, :name, __MODULE__),
      start: {__MODULE__, :start_link, [opts]},
      restart: :transient,
      type: :worker
    }
  end

  @doc """
  Starts a subscription process linked to the caller.

  Options are validated synchronously: an unknown topic or model key, a
  missing `:client`, a client without `x-api-key` or a usable `:base_url`
  raises `ArgumentError` here. The connection itself is established
  asynchronously; watch for `{:unifi_protect, pid, :connected}`.

  ## Examples

      {:ok, sub} =
        UnifiApi.Protect.Subscription.start_link(
          client: client,
          topic: {:updates, ["camera", "event"]}
        )

      receive do
        {:unifi_protect, ^sub, %{"type" => "update", "item" => item}} -> item
      end
  """
  @spec start_link([option()]) :: GenServer.on_start()
  def start_link(opts) when is_list(opts) do
    {gen_opts, opts} = Keyword.split(opts, [:name])
    config = build_config!(opts)
    GenServer.start_link(__MODULE__, config, gen_opts)
  end

  @doc """
  Stops the subscription, closing the WebSocket gracefully.

  ## Examples

      :ok = UnifiApi.Protect.Subscription.stop(sub)
  """
  @spec stop(GenServer.server()) :: :ok
  def stop(server), do: GenServer.stop(server, :normal)

  # --- Option validation / target derivation ---

  defp build_config!(opts) do
    client =
      case Keyword.fetch(opts, :client) do
        {:ok, %Req.Request{} = client} ->
          client

        {:ok, other} ->
          raise ArgumentError, "expected :client to be a Req.Request, got: #{inspect(other)}"

        :error ->
          raise ArgumentError, "#{inspect(__MODULE__)} requires the :client option"
      end

    subscriber = Keyword.get(opts, :subscriber, self())

    unless is_pid(subscriber) do
      raise ArgumentError, "expected :subscriber to be a pid, got: #{inspect(subscriber)}"
    end

    connect_timeout = Keyword.get(opts, :connect_timeout, @default_connect_timeout)

    unless is_integer(connect_timeout) and connect_timeout > 0 do
      raise ArgumentError,
            "expected :connect_timeout to be a positive integer, got: #{inspect(connect_timeout)}"
    end

    reconnect = Keyword.get(opts, :reconnect, true)

    unless is_boolean(reconnect) do
      raise ArgumentError, "expected :reconnect to be a boolean, got: #{inspect(reconnect)}"
    end

    {http_scheme, ws_scheme, host, port, base_path} = parse_base_url!(client)

    %{
      http_scheme: http_scheme,
      ws_scheme: ws_scheme,
      host: host,
      port: port,
      path:
        base_path <> Client.prefix(client, :protect) <> topic_path!(Keyword.fetch(opts, :topic)),
      headers: [{"x-api-key", api_key!(client)}],
      transport_opts:
        Keyword.put(transport_opts!(client, http_scheme, opts), :timeout, connect_timeout),
      connect_timeout: connect_timeout,
      reconnect: reconnect,
      backoff: backoff!(Keyword.get(opts, :backoff, @default_backoff)),
      subscriber: subscriber
    }
  end

  defp topic_path!({:ok, :devices}), do: "/v1/subscribe/devices"
  defp topic_path!({:ok, :events}), do: "/v1/subscribe/events"

  defp topic_path!({:ok, {:updates, [_ | _] = keys}}) do
    case Enum.reject(keys, &(&1 in @model_keys)) do
      [] ->
        # Every key is from the fixed alphanumeric set, so the comma-joined
        # value needs no escaping (and `,` is legal in a query, RFC 3986).
        "/v1/subscribe/updates?modelKeys=" <> (keys |> Enum.uniq() |> Enum.join(","))

      invalid ->
        raise ArgumentError,
              "invalid Protect model key(s) #{inspect(invalid)}; allowed: #{inspect(@model_keys)}"
    end
  end

  defp topic_path!({:ok, other}) do
    raise ArgumentError,
          "invalid :topic #{inspect(other)}; expected :devices, :events or " <>
            "{:updates, model_keys} with a non-empty list of #{inspect(@model_keys)}"
  end

  defp topic_path!(:error),
    do: raise(ArgumentError, "#{inspect(__MODULE__)} requires the :topic option")

  defp parse_base_url!(client) do
    case client.options[:base_url] do
      base_url when is_binary(base_url) ->
        uri = URI.parse(base_url)

        {http_scheme, ws_scheme} =
          case uri.scheme do
            "https" ->
              {:https, :wss}

            "http" ->
              {:http, :ws}

            _ ->
              raise ArgumentError,
                    "client :base_url must be an http(s) URL, got: #{inspect(base_url)}"
          end

        if uri.host in [nil, ""] do
          raise ArgumentError, "client :base_url has no host: #{inspect(base_url)}"
        end

        {http_scheme, ws_scheme, uri.host, uri.port, String.trim_trailing(uri.path || "", "/")}

      other ->
        raise ArgumentError, "client has no usable :base_url (got: #{inspect(other)})"
    end
  end

  # `UnifiApi.new/1` injects the key through a request step closing over it
  # (so it never appears in `Inspect` output); a hand-built client may carry
  # it as a plain header. Running just that one step covers both.
  defp api_key!(client) do
    request =
      case Keyword.fetch(client.request_steps, :unifi_api_key) do
        {:ok, step} -> step.(client)
        :error -> client
      end

    case Req.Request.get_header(request, "x-api-key") do
      [key | _] when is_binary(key) and key != "" ->
        key

      _ ->
        raise ArgumentError,
              "client has no x-api-key; build it with UnifiApi.new(api_key: ...) — " <>
                "Protect subscriptions authenticate with the API key only"
    end
  end

  defp transport_opts!(client, http_scheme, opts) do
    finch = client.options[:finch] || []

    case Keyword.fetch(opts, :transport_opts) do
      {:ok, transport_opts} when is_list(transport_opts) ->
        transport_opts

      {:ok, other} ->
        raise ArgumentError,
              "expected :transport_opts to be a keyword list, got: #{inspect(other)}"

      :error ->
        cond do
          match?([_ | _], finch[:conn_opts][:transport_opts]) ->
            finch[:conn_opts][:transport_opts]

          finch[:name] != nil and http_scheme == :https ->
            raise ArgumentError,
                  "the client routes requests through the consumer-owned Finch pool " <>
                    "#{inspect(finch[:name])}, whose TLS options are not visible here; pass " <>
                    ":transport_opts explicitly (e.g. the transport_opts configured on that pool)"

          true ->
            []
        end
    end
  end

  defp backoff!({initial, max} = backoff)
       when is_integer(initial) and is_integer(max) and initial > 0 and max >= initial,
       do: backoff

  defp backoff!(other) do
    raise ArgumentError,
          "expected :backoff to be {initial_ms, max_ms} with 0 < initial_ms <= max_ms, " <>
            "got: #{inspect(other)}"
  end

  # --- GenServer callbacks ---

  @impl true
  def init(config) do
    state =
      Map.merge(config, %{
        monitor: Process.monitor(config.subscriber),
        attempt: 0,
        conn: nil,
        request_ref: nil,
        websocket: nil,
        phase: :disconnected,
        upgrade: nil,
        upgrade_timer: nil
      })

    {:ok, state, {:continue, :connect}}
  end

  @impl true
  def handle_continue(:connect, state), do: connect(state)

  @impl true
  def handle_info(:connect, %{phase: :disconnected} = state), do: connect(state)

  def handle_info({:upgrade_timeout, ref}, %{phase: :upgrading, request_ref: ref} = state) do
    failure(%{state | upgrade_timer: nil}, upgrade_error(state, :timeout))
  end

  def handle_info({:DOWN, ref, :process, _pid, _reason}, %{monitor: ref} = state) do
    {:stop, :normal, state}
  end

  def handle_info(message, %{conn: conn} = state) when conn != nil do
    case Mint.WebSocket.stream(conn, message) do
      {:ok, conn, responses} ->
        %{state | conn: conn} |> handle_responses(responses) |> continue()

      {:error, conn, error, responses} ->
        case handle_responses(%{state | conn: conn}, responses) do
          {:ok, state} -> failure(state, upgrade_error(state, error_reason(error)))
          {:error, reason, state} -> failure(state, reason)
        end

      :unknown ->
        {:noreply, state}
    end
  end

  # Stale timers and socket messages of an already-closed connection.
  def handle_info(_message, state), do: {:noreply, state}

  @impl true
  def terminate(_reason, state) do
    if state.phase == :connected, do: send_frame(state, {:close, 1_000, ""})
    close_conn(state)
    :ok
  end

  @impl true
  def format_status(%{state: state} = status) when is_map(state) do
    %{status | state: %{state | headers: :redacted, conn: state.conn && :redacted}}
  end

  def format_status(status), do: status

  # --- Connection ---

  defp connect(state) do
    with {:ok, conn} <-
           Mint.HTTP.connect(state.http_scheme, state.host, state.port,
             protocols: [:http1],
             transport_opts: state.transport_opts
           ),
         {:ok, conn, ref} <- upgrade(conn, state) do
      timer = Process.send_after(self(), {:upgrade_timeout, ref}, state.connect_timeout)

      {:noreply,
       %{
         state
         | conn: conn,
           request_ref: ref,
           phase: :upgrading,
           upgrade: %{status: nil, headers: [], body: []},
           upgrade_timer: timer
       }}
    else
      {:error, reason} -> failure(state, transport_error(reason))
    end
  end

  # `Mint.HTTP.connect/4` returns Mint's opaque connection types, and
  # `Mint.WebSocket.upgrade/5`'s success typing pattern-matches on the
  # concrete structs, so OTP 27's Dialyzer reports `call_with_opaque` for
  # every caller of `upgrade/5`. Passing the connection straight from
  # `connect/4` is the documented usage; suppressed for this function only.
  @dialyzer {:nowarn_function, upgrade: 2}
  defp upgrade(conn, state) do
    case Mint.WebSocket.upgrade(state.ws_scheme, conn, state.path, state.headers) do
      {:ok, conn, ref} ->
        {:ok, conn, ref}

      {:error, conn, reason} ->
        Mint.HTTP.close(conn)
        {:error, reason}
    end
  end

  defp continue({:ok, state}), do: {:noreply, state}
  defp continue({:error, reason, state}), do: failure(state, reason)

  defp handle_responses(state, responses) do
    Enum.reduce_while(responses, {:ok, state}, fn response, {:ok, state} ->
      case handle_response(response, state) do
        {:ok, state} -> {:cont, {:ok, state}}
        {:error, _reason, _state} = error -> {:halt, error}
      end
    end)
  end

  defp handle_response({:status, ref, status}, %{request_ref: ref, phase: :upgrading} = state),
    do: {:ok, put_in(state.upgrade.status, status)}

  defp handle_response({:headers, ref, headers}, %{request_ref: ref, phase: :upgrading} = state),
    do: {:ok, put_in(state.upgrade.headers, headers)}

  defp handle_response({:data, ref, data}, %{request_ref: ref, phase: :upgrading} = state),
    do: {:ok, update_in(state.upgrade.body, &[&1 | data])}

  defp handle_response({:done, ref}, %{request_ref: ref, phase: :upgrading} = state),
    do: finish_upgrade(state)

  defp handle_response({:data, ref, data}, %{request_ref: ref, phase: :connected} = state),
    do: decode_frames(state, data)

  defp handle_response({:error, ref, reason}, %{request_ref: ref} = state),
    do: {:error, upgrade_error(state, error_reason(reason)), state}

  defp handle_response(_other, state), do: {:ok, state}

  # Dialyzer misreads `Mint.WebSocket.new/4` through Mint's opaque types,
  # differently per OTP release: OTP 29 decides it can only return
  # `{:error, _, _}` (flagging the `{:ok, conn, websocket}` clause as
  # unmatchable), OTP 27 types the returned websocket as the concrete
  # `%Mint.WebSocket{}` struct and then rejects passing it on to
  # `decode_frames/2` as the opaque `Mint.WebSocket.t()`. That clause is the
  # path every successful upgrade takes — exercised end to end by the
  # message-delivery tests against `test/support/ws_server.ex` — so warnings
  # are suppressed for this function only.
  @dialyzer {:nowarn_function, finish_upgrade: 1}
  defp finish_upgrade(%{upgrade: %{status: 101} = upgrade} = state) do
    cancel_upgrade_timer(state)

    case Mint.WebSocket.new(state.conn, state.request_ref, 101, upgrade.headers) do
      {:ok, conn, websocket} ->
        state = %{
          state
          | conn: conn,
            websocket: websocket,
            phase: :connected,
            upgrade: nil,
            upgrade_timer: nil,
            attempt: 0
        }

        notify(state, :connected)

        # Bytes that arrived in the same packet as the 101 response are
        # already WebSocket frames.
        case IO.iodata_to_binary(upgrade.body) do
          "" -> {:ok, state}
          data -> decode_frames(state, data)
        end

      {:error, conn, reason} ->
        {:error, transport_error(reason), %{state | conn: conn, upgrade_timer: nil}}
    end
  end

  defp finish_upgrade(state) do
    cancel_upgrade_timer(state)
    {:error, upgrade_error(state, :closed), %{state | upgrade_timer: nil}}
  end

  # The upgrade's own HTTP status wins over whatever transport-level error
  # surfaced alongside it: a 401 followed by the server closing the socket
  # is an auth failure, not a `:closed`.
  defp upgrade_error(%{phase: :upgrading, upgrade: %{status: status} = upgrade}, _reason)
       when is_integer(status) and status != 101 do
    body = IO.iodata_to_binary(upgrade.body)

    case status do
      401 ->
        %UnifiApi.AuthError{
          status: 401,
          body_preview: Client.scrub_body_preview(body),
          reason: :unauthorized
        }

      403 ->
        %UnifiApi.AuthError{
          status: 403,
          body_preview: Client.scrub_body_preview(body),
          reason: :forbidden
        }

      _ ->
        %UnifiApi.ApiError{status: status, body_preview: Client.scrub_body_preview(body)}
    end
  end

  defp upgrade_error(_state, reason), do: %UnifiApi.TransportError{reason: reason}

  # --- Frames ---

  defp decode_frames(state, data) do
    case Mint.WebSocket.decode(state.websocket, data) do
      {:ok, websocket, frames} ->
        Enum.reduce_while(frames, {:ok, %{state | websocket: websocket}}, fn frame,
                                                                             {:ok, state} ->
          case handle_frame(frame, state) do
            {:ok, state} -> {:cont, {:ok, state}}
            {:error, _reason, _state} = error -> {:halt, error}
          end
        end)

      {:error, websocket, reason} ->
        {:error, transport_error(reason), %{state | websocket: websocket}}
    end
  end

  defp handle_frame({:text, text}, state) do
    case JSON.decode(text) do
      {:ok, message} when is_map(message) ->
        notify(state, message)

      {:ok, _not_an_object} ->
        Logger.debug(
          "#{inspect(__MODULE__)} dropped a non-object JSON frame (#{byte_size(text)} bytes)"
        )

      {:error, _reason} ->
        Logger.debug(
          "#{inspect(__MODULE__)} dropped an undecodable text frame (#{byte_size(text)} bytes)"
        )
    end

    {:ok, state}
  end

  defp handle_frame({:ping, data}, state) do
    case send_frame(state, {:pong, data}) do
      {:ok, state} -> {:ok, state}
      {:error, reason} -> {:error, reason, state}
    end
  end

  defp handle_frame({:close, code, reason}, state) do
    # Acknowledge per RFC 6455 §5.5.1; the connection is torn down either way.
    _ = send_frame(state, {:close, code || 1_000, ""})
    {:error, {:remote_close, code, reason}, state}
  end

  defp handle_frame({:binary, data}, state) do
    Logger.debug("#{inspect(__MODULE__)} dropped a binary frame (#{byte_size(data)} bytes)")
    {:ok, state}
  end

  defp handle_frame({:pong, _data}, state), do: {:ok, state}

  defp handle_frame({:error, reason}, state) do
    Logger.debug("#{inspect(__MODULE__)} dropped a malformed frame: #{inspect(reason)}")
    {:ok, state}
  end

  defp send_frame(state, frame) do
    with {:ok, websocket, data} <- Mint.WebSocket.encode(state.websocket, frame),
         {:ok, conn} <- Mint.WebSocket.stream_request_body(state.conn, state.request_ref, data) do
      {:ok, %{state | websocket: websocket, conn: conn}}
    else
      {:error, _websocket_or_conn, reason} -> {:error, transport_error(reason)}
    end
  end

  # --- Failure / reconnect ---

  defp failure(state, reason) do
    cancel_upgrade_timer(state)
    state = close_conn(state)
    notify(state, {:disconnected, reason})

    cond do
      match?(%UnifiApi.AuthError{}, reason) ->
        {:stop, {:shutdown, reason}, state}

      not state.reconnect ->
        {:stop, {:shutdown, reason}, state}

      true ->
        Process.send_after(self(), :connect, backoff_delay(state))
        {:noreply, %{state | attempt: state.attempt + 1}}
    end
  end

  defp backoff_delay(%{backoff: {initial, max}, attempt: attempt}) do
    delay = min(initial * Integer.pow(2, min(attempt, @max_backoff_exponent)), max)
    half = div(delay, 2)
    half + :rand.uniform(delay - half + 1) - 1
  end

  defp close_conn(%{conn: nil} = state), do: state

  defp close_conn(state) do
    {:ok, _conn} = Mint.HTTP.close(state.conn)

    %{
      state
      | conn: nil,
        request_ref: nil,
        websocket: nil,
        phase: :disconnected,
        upgrade: nil,
        upgrade_timer: nil
    }
  end

  defp cancel_upgrade_timer(%{upgrade_timer: nil}), do: :ok
  defp cancel_upgrade_timer(%{upgrade_timer: timer}), do: Process.cancel_timer(timer)

  defp notify(state, payload), do: send(state.subscriber, {:unifi_protect, self(), payload})

  defp transport_error(reason), do: %UnifiApi.TransportError{reason: error_reason(reason)}

  # Mint's error structs all carry `:reason`; unwrap so no Mint type leaks.
  defp error_reason(%{__exception__: true, reason: reason}), do: reason
  defp error_reason(reason), do: reason
end
