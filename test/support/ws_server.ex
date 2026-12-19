defmodule UnifiApi.TestWSServer do
  @moduledoc """
  Minimal RFC 6455 WebSocket server over `:gen_tcp` for exercising
  `UnifiApi.Protect.Subscription` end to end.

  Every accepted connection is served by its own handler process, which
  reports to the test process that started the server:

    * `{:ws_request, handler, %{path: path, query: query, headers: headers}}`
      — the upgrade request was received (`headers` is a map with
      lowercased names). Sent before the response is written.
    * `{:ws_frame, handler, frame}` — a client frame was decoded (client
      frames are masked; this unmasks them). `frame` is `{:text, binary}`,
      `{:binary, binary}`, `{:ping, binary}`, `{:pong, binary}` or
      `{:close, code | nil, reason}`.
    * `{:ws_closed, handler}` — the client closed the TCP connection.

  The test drives a connection with `send_text/2`, `send_ping/2`,
  `send_close/3` and `close/1`. Server frames are unmasked, as RFC 6455
  requires.
  """

  @guid "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

  @doc """
  Starts listening on `127.0.0.1` and returns the port.

  Options:

    * `:status` — status answered to every upgrade request. `101` (default)
      completes the WebSocket handshake; anything else is sent as a plain
      HTTP response with a small JSON body, after which the socket closes.

  The listener and all handlers die with the calling test.
  """
  @spec start(keyword()) :: pos_integer()
  def start(opts \\ []) do
    status = Keyword.get(opts, :status, 101)

    {:ok, listen} =
      :gen_tcp.listen(0, [
        :binary,
        active: false,
        packet: :raw,
        reuseaddr: true,
        ip: {127, 0, 0, 1}
      ])

    {:ok, port} = :inet.port(listen)
    test = self()

    acceptor = spawn(fn -> accept_loop(listen, test, status) end)

    ExUnit.Callbacks.on_exit(fn ->
      Process.exit(acceptor, :kill)
      :gen_tcp.close(listen)
    end)

    port
  end

  @doc "Sends an unmasked text frame."
  @spec send_text(pid(), binary()) :: :ok
  def send_text(handler, text), do: push(handler, encode(0x1, text))

  @doc "Sends a ping frame with `data` as payload."
  @spec send_ping(pid(), binary()) :: :ok
  def send_ping(handler, data), do: push(handler, encode(0x9, data))

  @doc "Sends a close frame with `code` and `reason`."
  @spec send_close(pid(), non_neg_integer(), binary()) :: :ok
  def send_close(handler, code, reason \\ ""),
    do: push(handler, encode(0x8, <<code::16, reason::binary>>))

  @doc "Closes the TCP connection without a close frame."
  @spec close(pid()) :: :ok
  def close(handler) do
    send(handler, :close)
    :ok
  end

  defp push(handler, data) do
    send(handler, {:push, data})
    :ok
  end

  # --- Acceptor ---

  defp accept_loop(listen, test, status) do
    case :gen_tcp.accept(listen) do
      {:ok, socket} ->
        handler = spawn(fn -> handler_init(test, status) end)
        :ok = :gen_tcp.controlling_process(socket, handler)
        send(handler, {:socket, socket})
        accept_loop(listen, test, status)

      {:error, _closed} ->
        :ok
    end
  end

  # --- Connection handler ---

  # Handlers are not linked to the acceptor (a crashing handler must not take
  # the listener down mid-test); they watch the test process instead.
  defp handler_init(test, status) do
    Process.monitor(test)

    receive do
      {:socket, socket} ->
        {request, rest} = read_request(socket, "")
        send(test, {:ws_request, self(), request})
        respond(socket, request, status, test, rest)
    end
  end

  defp read_request(socket, buffer) do
    case :binary.split(buffer, "\r\n\r\n") do
      [head, rest] ->
        {parse_request(head), rest}

      [_incomplete] ->
        case :gen_tcp.recv(socket, 0, 5_000) do
          {:ok, data} -> read_request(socket, buffer <> data)
          {:error, _closed} -> exit(:normal)
        end
    end
  end

  defp parse_request(head) do
    [request_line | header_lines] = String.split(head, "\r\n")
    ["GET", target, "HTTP/1.1"] = String.split(request_line, " ")
    uri = URI.parse(target)

    headers =
      Map.new(header_lines, fn line ->
        [name, value] = String.split(line, ":", parts: 2)
        {String.downcase(name), String.trim(value)}
      end)

    %{path: uri.path, query: uri.query, headers: headers}
  end

  defp respond(socket, request, 101, test, rest) do
    accept =
      :crypto.hash(:sha, request.headers["sec-websocket-key"] <> @guid) |> Base.encode64()

    :ok =
      :gen_tcp.send(
        socket,
        "HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: Upgrade\r\n" <>
          "sec-websocket-accept: #{accept}\r\n\r\n"
      )

    :ok = :inet.setopts(socket, active: :once)
    frame_loop(socket, test, rest)
  end

  defp respond(socket, _request, status, _test, _rest) do
    body = ~s({"error":"status #{status}"})

    :ok =
      :gen_tcp.send(
        socket,
        "HTTP/1.1 #{status} Nope\r\ncontent-type: application/json\r\n" <>
          "content-length: #{byte_size(body)}\r\nconnection: close\r\n\r\n" <> body
      )

    :gen_tcp.close(socket)
  end

  defp frame_loop(socket, test, buffer) do
    buffer = emit_frames(buffer, test)

    receive do
      {:tcp, ^socket, data} ->
        :ok = :inet.setopts(socket, active: :once)
        frame_loop(socket, test, buffer <> data)

      {:tcp_closed, ^socket} ->
        send(test, {:ws_closed, self()})

      {:push, data} ->
        _ = :gen_tcp.send(socket, data)
        frame_loop(socket, test, buffer)

      :close ->
        :gen_tcp.close(socket)

      {:DOWN, _ref, :process, _test, _reason} ->
        :gen_tcp.close(socket)
    end
  end

  defp emit_frames(buffer, test) do
    case decode(buffer) do
      {:ok, frame, rest} ->
        send(test, {:ws_frame, self(), frame})
        emit_frames(rest, test)

      :more ->
        buffer
    end
  end

  # --- Framing ---

  defp encode(opcode, payload) do
    len = byte_size(payload)

    header =
      cond do
        len < 126 -> <<1::1, 0::3, opcode::4, 0::1, len::7>>
        len < 65_536 -> <<1::1, 0::3, opcode::4, 0::1, 126::7, len::16>>
        true -> <<1::1, 0::3, opcode::4, 0::1, 127::7, len::64>>
      end

    header <> payload
  end

  # Client frames are always masked (RFC 6455 §5.3). Fragmentation is not
  # needed by the client under test, so each frame is treated as final.
  defp decode(<<_fin::1, _rsv::3, opcode::4, 1::1, 126::7, len::16, rest::binary>>),
    do: decode_payload(opcode, len, rest)

  defp decode(<<_fin::1, _rsv::3, opcode::4, 1::1, 127::7, len::64, rest::binary>>),
    do: decode_payload(opcode, len, rest)

  defp decode(<<_fin::1, _rsv::3, opcode::4, 1::1, len::7, rest::binary>>) when len < 126,
    do: decode_payload(opcode, len, rest)

  defp decode(_incomplete), do: :more

  defp decode_payload(opcode, len, data) when byte_size(data) >= len + 4 do
    <<mask::binary-4, payload::binary-size(^len), rest::binary>> = data
    {:ok, frame(opcode, unmask(payload, mask)), rest}
  end

  defp decode_payload(_opcode, _len, _incomplete), do: :more

  defp unmask(payload, mask) do
    mask_bytes = :binary.bin_to_list(mask)

    payload
    |> :binary.bin_to_list()
    |> Enum.with_index()
    |> Enum.map(fn {byte, i} -> Bitwise.bxor(byte, Enum.at(mask_bytes, rem(i, 4))) end)
    |> :binary.list_to_bin()
  end

  defp frame(0x1, payload), do: {:text, payload}
  defp frame(0x2, payload), do: {:binary, payload}
  defp frame(0x8, <<code::16, reason::binary>>), do: {:close, code, reason}
  defp frame(0x8, <<>>), do: {:close, nil, ""}
  defp frame(0x9, payload), do: {:ping, payload}
  defp frame(0xA, payload), do: {:pong, payload}
end
