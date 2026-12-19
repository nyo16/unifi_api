defmodule UnifiApi.Network.NetworksTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Network.Networks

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

  test "get_references/3" do
    client = assert_request("GET", "/v1/sites/s1/networks/n1/references")
    assert {:ok, _} = Networks.get_references(client, @site, "n1")
  end

  test "get_references/3 surfaces ApiError on 404" do
    assert {:error, %UnifiApi.ApiError{status: 404}} =
             Networks.get_references(error_client("GET", 404), @site, "n1")
  end
end
