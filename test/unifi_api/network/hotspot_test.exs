defmodule UnifiApi.Network.HotspotTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Network.Hotspot

  @site "s1"

  defp test_client(plug) do
    Req.new(base_url: "http://localhost", plug: plug, retry: false)
  end

  defp assert_request(method, path, query \\ %{}, body \\ nil) do
    test_client(fn conn ->
      assert conn.method == method
      assert conn.request_path == "/proxy/network/integration#{path}"
      conn = Plug.Conn.fetch_query_params(conn)
      assert conn.query_params == query
      {:ok, raw, conn} = Plug.Conn.read_body(conn)
      if body, do: assert(JSON.decode!(raw) == body)
      Req.Test.json(conn, %{"ok" => true})
    end)
  end

  defp stream_client(path) do
    test_client(fn conn ->
      assert conn.method == "GET"
      assert conn.request_path == "/proxy/network/integration#{path}"
      offset = String.to_integer(Plug.Conn.fetch_query_params(conn).query_params["offset"] || "0")
      data = if offset == 0, do: [%{"id" => 1}, %{"id" => 2}], else: [%{"id" => 3}]

      Req.Test.json(conn, %{
        "offset" => offset,
        "limit" => 2,
        "count" => length(data),
        "totalCount" => 3,
        "data" => data
      })
    end)
  end

  defp error_client(method, status) do
    test_client(fn conn ->
      assert conn.method == method

      conn
      |> Plug.Conn.put_resp_content_type("application/json")
      |> Plug.Conn.send_resp(status, JSON.encode!(%{"error" => "boom"}))
    end)
  end

  defp assert_stream(path, fun) do
    client = stream_client(path)
    assert [%{"id" => 1}, %{"id" => 2}, %{"id" => 3}] = fun.(client) |> Enum.to_list()
  end

  test "delete_vouchers/3 sends the required filter" do
    client =
      assert_request("DELETE", "/v1/sites/s1/hotspot/vouchers", %{"filter" => "expired.eq(true)"})

    assert {:ok, _} = Hotspot.delete_vouchers(client, @site, "expired.eq(true)")
  end

  test "list_guests/3" do
    client =
      assert_request("GET", "/v1/sites/s1/hotspot/guests", %{"limit" => "5", "offset" => "0"})

    assert {:ok, _} = Hotspot.list_guests(client, @site, limit: 5, offset: 0)
  end

  test "stream_guests/3 paginates the envelope" do
    assert_stream("/v1/sites/s1/hotspot/guests", &Hotspot.stream_guests(&1, @site, limit: 2))
  end

  test "get_guest/3" do
    client = assert_request("GET", "/v1/sites/s1/hotspot/guests/g1")
    assert {:ok, _} = Hotspot.get_guest(client, @site, "g1")
  end

  test "unauthorize_guest/3" do
    client = assert_request("DELETE", "/v1/sites/s1/hotspot/guests/g1")
    assert {:ok, _} = Hotspot.unauthorize_guest(client, @site, "g1")
  end

  test "unauthorize_guests/3 sends the required filter" do
    filter = "guestDetails.roomNumber.eq('101')"
    client = assert_request("DELETE", "/v1/sites/s1/hotspot/guests", %{"filter" => filter})
    assert {:ok, _} = Hotspot.unauthorize_guests(client, @site, filter)
  end

  test "issue_personal_wifi_password/3" do
    client =
      assert_request("POST", "/v1/sites/s1/hotspot/guests/g1/personal-wifi-password", %{}, %{})

    assert {:ok, _} = Hotspot.issue_personal_wifi_password(client, @site, "g1")
  end

  test "revoke_personal_wifi_password/3" do
    client = assert_request("DELETE", "/v1/sites/s1/hotspot/guests/g1/personal-wifi-password")
    assert {:ok, _} = Hotspot.revoke_personal_wifi_password(client, @site, "g1")
  end

  test "unauthorize_guests/3 surfaces ApiError on 400" do
    assert {:error, %UnifiApi.ApiError{status: 400}} =
             Hotspot.unauthorize_guests(error_client("DELETE", 400), @site, "id.eq(x)")
  end
end
