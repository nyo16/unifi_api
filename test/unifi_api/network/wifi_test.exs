defmodule UnifiApi.Network.WifiTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Network.Wifi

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

  defp error_client(method, status) do
    test_client(fn conn ->
      assert conn.method == method

      conn
      |> Plug.Conn.put_resp_content_type("application/json")
      |> Plug.Conn.send_resp(status, JSON.encode!(%{"error" => "boom"}))
    end)
  end

  test "get/3" do
    client = assert_request("GET", "/v1/sites/s1/wifi/broadcasts/x1")
    assert {:ok, _} = Wifi.get(client, @site, "x1")
  end

  test "create/3" do
    body = %{"name" => "n"}
    client = assert_request("POST", "/v1/sites/s1/wifi/broadcasts", %{}, body)
    assert {:ok, _} = Wifi.create(client, @site, body)
  end

  test "update/4" do
    body = %{"name" => "n2"}
    client = assert_request("PUT", "/v1/sites/s1/wifi/broadcasts/x1", %{}, body)
    assert {:ok, _} = Wifi.update(client, @site, "x1", body)
  end

  test "delete/3" do
    client = assert_request("DELETE", "/v1/sites/s1/wifi/broadcasts/x1")
    assert {:ok, _} = Wifi.delete(client, @site, "x1")
  end

  test "create/3 surfaces ApiError on 422" do
    assert {:error, %UnifiApi.ApiError{status: 422}} =
             Wifi.create(error_client("POST", 422), @site, %{})
  end

  test "delete/4 with force" do
    client = assert_request("DELETE", "/v1/sites/s1/wifi/broadcasts/x1", %{"force" => "true"})
    assert {:ok, _} = Wifi.delete(client, @site, "x1", params: [force: true])
  end
end
