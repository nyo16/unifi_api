defmodule UnifiApi.Network.SwitchingTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Network.Switching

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

  test "list_lags/3" do
    client = assert_request("GET", "/v1/sites/s1/switching/lags", %{"filter" => "id.eq(a)"})
    assert {:ok, _} = Switching.list_lags(client, @site, filter: "id.eq(a)")
  end

  test "stream_lags/3 paginates the envelope" do
    assert_stream("/v1/sites/s1/switching/lags", &Switching.stream_lags(&1, @site, limit: 2))
  end

  test "get_lag/3" do
    client = assert_request("GET", "/v1/sites/s1/switching/lags/x1")
    assert {:ok, _} = Switching.get_lag(client, @site, "x1")
  end

  test "list_mc_lag_domains/3" do
    client =
      assert_request("GET", "/v1/sites/s1/switching/mc-lag-domains", %{"filter" => "id.eq(a)"})

    assert {:ok, _} = Switching.list_mc_lag_domains(client, @site, filter: "id.eq(a)")
  end

  test "stream_mc_lag_domains/3 paginates the envelope" do
    assert_stream(
      "/v1/sites/s1/switching/mc-lag-domains",
      &Switching.stream_mc_lag_domains(&1, @site, limit: 2)
    )
  end

  test "get_mc_lag_domain/3" do
    client = assert_request("GET", "/v1/sites/s1/switching/mc-lag-domains/x1")
    assert {:ok, _} = Switching.get_mc_lag_domain(client, @site, "x1")
  end

  test "list_switch_stacks/3" do
    client =
      assert_request("GET", "/v1/sites/s1/switching/switch-stacks", %{"filter" => "id.eq(a)"})

    assert {:ok, _} = Switching.list_switch_stacks(client, @site, filter: "id.eq(a)")
  end

  test "stream_switch_stacks/3 paginates the envelope" do
    assert_stream(
      "/v1/sites/s1/switching/switch-stacks",
      &Switching.stream_switch_stacks(&1, @site, limit: 2)
    )
  end

  test "get_switch_stack/3" do
    client = assert_request("GET", "/v1/sites/s1/switching/switch-stacks/x1")
    assert {:ok, _} = Switching.get_switch_stack(client, @site, "x1")
  end

  test "get_lag/3 surfaces ApiError on 404" do
    assert {:error, %UnifiApi.ApiError{status: 404}} =
             Switching.get_lag(error_client("GET", 404), @site, "x1")
  end
end
