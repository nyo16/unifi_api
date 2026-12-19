defmodule UnifiApi.Network.FirewallTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Network.Firewall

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

  test "get_policy_ordering/4" do
    client =
      assert_request("GET", "/v1/sites/s1/firewall/policies/ordering", %{
        "sourceFirewallZoneId" => "z1",
        "destinationFirewallZoneId" => "z2"
      })

    assert {:ok, _} = Firewall.get_policy_ordering(client, @site, "z1", "z2")
  end

  test "update_policy_ordering/5" do
    body = %{
      "orderedFirewallPolicyIds" => %{"beforeSystemDefined" => ["p1"], "afterSystemDefined" => []}
    }

    client =
      assert_request(
        "PUT",
        "/v1/sites/s1/firewall/policies/ordering",
        %{"sourceFirewallZoneId" => "z1", "destinationFirewallZoneId" => "z2"},
        body
      )

    assert {:ok, _} = Firewall.update_policy_ordering(client, @site, "z1", "z2", body)
  end

  test "get_policy_ordering/4 rejects traversal in zone ids" do
    assert_raise ArgumentError, fn ->
      Firewall.get_policy_ordering(test_client(fn _ -> flunk("sent") end), @site, "../x", "z2")
    end
  end

  test "get_policy/3" do
    client = assert_request("GET", "/v1/sites/s1/firewall/policies/p1")
    assert {:ok, _} = Firewall.get_policy(client, @site, "p1")
  end

  test "patch_policy/4" do
    body = %{"loggingEnabled" => true}
    client = assert_request("PATCH", "/v1/sites/s1/firewall/policies/p1", %{}, body)
    assert {:ok, _} = Firewall.patch_policy(client, @site, "p1", body)
  end

  test "patch_policy/4 surfaces ApiError on 400" do
    assert {:error, %UnifiApi.ApiError{status: 400}} =
             Firewall.patch_policy(error_client("PATCH", 400), @site, "p1", %{})
  end
end
