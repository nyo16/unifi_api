defmodule UnifiApi.Network.SitesFindTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Network.Sites

  # Serves `sites` through the integration API's list envelope, at most
  # `per_page` per response regardless of the requested `limit` — the way a
  # controller caps page size — so lookups have to walk every page.
  defp test_client(sites, per_page \\ 1, requests \\ nil) do
    Req.new(
      base_url: "http://localhost",
      plug: fn conn ->
        if requests, do: :counters.add(requests, 1, 1)
        offset = String.to_integer(Plug.Conn.fetch_query_params(conn).query_params["offset"])
        page = Enum.slice(sites, offset, per_page)

        Req.Test.json(conn, %{
          "offset" => offset,
          "limit" => per_page,
          "count" => length(page),
          "totalCount" => length(sites),
          "data" => page
        })
      end,
      retry: false
    )
  end

  @sites [
    %{"id" => "id-default", "name" => "Default", "internalReference" => "default"},
    %{"id" => "id-branch", "name" => "Branch", "internalReference" => "br01"},
    %{"id" => "id-hq", "name" => "HQ", "internalReference" => "hq01"}
  ]

  describe "find_by_name/2" do
    test "returns the matching site from a later page" do
      assert {:ok, %{"id" => "id-hq"}} = Sites.find_by_name(test_client(@sites), "HQ")
    end

    test "stops paging at the first match" do
      requests = :counters.new(1, [])

      assert {:ok, %{"id" => "id-branch"}} =
               Sites.find_by_name(test_client(@sites, 1, requests), "Branch")

      assert :counters.get(requests, 1) == 2
    end

    test "returns :not_found after walking every page" do
      requests = :counters.new(1, [])

      assert {:error, :not_found} = Sites.find_by_name(test_client(@sites, 1, requests), "Nope")
      assert :counters.get(requests, 1) == 3
    end

    test "is case-sensitive" do
      assert {:error, :not_found} = Sites.find_by_name(test_client(@sites), "hq")
    end

    test "a failure on a later page surfaces the umbrella error, not :not_found" do
      client =
        Req.new(
          base_url: "http://localhost",
          retry: false,
          plug: fn conn ->
            case Plug.Conn.fetch_query_params(conn).query_params["offset"] do
              "0" ->
                Req.Test.json(conn, %{
                  "offset" => 0,
                  "limit" => 1,
                  "count" => 1,
                  "totalCount" => 3,
                  "data" => [hd(@sites)]
                })

              _ ->
                conn
                |> Plug.Conn.put_resp_content_type("application/json")
                |> Plug.Conn.send_resp(502, JSON.encode!(%{"error" => "bad gateway"}))
            end
          end
        )

      assert {:error, %UnifiApi.ApiError{status: 502}} = Sites.find_by_name(client, "HQ")
    end
  end

  describe "find_by_internal_reference/2" do
    test "matches against internalReference field" do
      assert {:ok, %{"id" => "id-hq"}} =
               Sites.find_by_internal_reference(test_client(@sites), "hq01")
    end

    test "returns :not_found when no site matches" do
      assert {:error, :not_found} =
               Sites.find_by_internal_reference(test_client(@sites), "missing")
    end
  end
end
