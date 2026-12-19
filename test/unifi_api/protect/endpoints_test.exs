defmodule UnifiApi.Protect.EndpointsTest do
  use ExUnit.Case, async: true

  alias UnifiApi.Protect

  @base "/proxy/protect/integration"

  defp test_client(plug) do
    Req.new(base_url: "http://localhost", headers: [{"x-api-key", "k"}], plug: plug, retry: false)
  end

  defp assert_request(method, path, extra_assert \\ nil) do
    test_client(fn conn ->
      assert conn.method == method
      assert conn.request_path == @base <> path
      if extra_assert, do: extra_assert.(conn)
      Req.Test.json(conn, %{"ok" => true})
    end)
  end

  defp assert_request_with_body(method, path, expected_body) do
    test_client(fn conn ->
      assert conn.method == method
      assert conn.request_path == @base <> path
      {:ok, raw, conn} = Plug.Conn.read_body(conn)
      assert JSON.decode!(raw) == expected_body
      Req.Test.json(conn, %{"ok" => true})
    end)
  end

  defp error_client(status) do
    test_client(fn conn ->
      conn
      |> Plug.Conn.put_resp_content_type("application/json")
      |> Plug.Conn.send_resp(status, JSON.encode!(%{"error" => "boom"}))
    end)
  end

  defp query(conn), do: URI.query_decoder(conn.query_string) |> Enum.to_list()

  describe "Cameras" do
    test "snapshot/3 passes channel and highQuality" do
      client =
        test_client(fn conn ->
          assert conn.method == "GET"
          assert conn.request_path == @base <> "/v1/cameras/cam-1/snapshot"
          q = query(conn)
          assert {"channel", "package"} in q
          assert {"highQuality", "true"} in q
          Plug.Conn.send_resp(conn, 200, "jpeg")
        end)

      assert {:ok, "jpeg"} =
               Protect.Cameras.snapshot(client, "cam-1", channel: "package", high_quality: true)
    end

    test "get_rtsps_streams/2" do
      client = assert_request("GET", "/v1/cameras/cam-1/rtsps-stream")
      assert {:ok, _} = Protect.Cameras.get_rtsps_streams(client, "cam-1")
    end

    test "create_rtsps_streams/3" do
      client =
        assert_request_with_body("POST", "/v1/cameras/cam-1/rtsps-stream", %{
          "qualities" => ["high", "low"]
        })

      assert {:ok, _} = Protect.Cameras.create_rtsps_streams(client, "cam-1", ["high", "low"])
    end

    test "delete_rtsps_streams/3 repeats the qualities param" do
      client =
        assert_request("DELETE", "/v1/cameras/cam-1/rtsps-stream", fn conn ->
          assert query(conn) == [{"qualities", "high"}, {"qualities", "package"}]
        end)

      assert {:ok, _} =
               Protect.Cameras.delete_rtsps_streams(client, "cam-1", ["high", "package"])
    end

    test "delete_rtsps_streams/3 rejects an empty list" do
      assert_raise FunctionClauseError, fn ->
        Protect.Cameras.delete_rtsps_streams(error_client(500), "cam-1", Enum.drop(["x"], 1))
      end
    end

    test "create_talkback_session/2" do
      client = assert_request_with_body("POST", "/v1/cameras/cam-1/talkback-session", %{})
      assert {:ok, _} = Protect.Cameras.create_talkback_session(client, "cam-1")
    end

    test "disable_mic_permanently/2" do
      client = assert_request_with_body("POST", "/v1/cameras/cam-1/disable-mic-permanently", %{})
      assert {:ok, _} = Protect.Cameras.disable_mic_permanently(client, "cam-1")
    end
  end

  describe "Liveviews" do
    test "create/2" do
      client = assert_request_with_body("POST", "/v1/liveviews", %{"name" => "A"})
      assert {:ok, _} = Protect.Liveviews.create(client, %{name: "A"})
    end

    test "update/3" do
      client = assert_request_with_body("PATCH", "/v1/liveviews/lv-1", %{"name" => "B"})
      assert {:ok, _} = Protect.Liveviews.update(client, "lv-1", %{name: "B"})
    end
  end

  test "Info.get/1" do
    client = assert_request("GET", "/v1/meta/info")
    assert {:ok, _} = Protect.Info.get(client)
  end

  # list/1, get/2 and (where present) update/3 for the device-style modules
  for {mod, path, update?} <- [
        {Protect.Sirens, "/v1/sirens", true},
        {Protect.Speakers, "/v1/speakers", true},
        {Protect.Relays, "/v1/relays", true},
        {Protect.AlarmHubs, "/v1/alarm-hubs", true},
        {Protect.Fobs, "/v1/fobs", true},
        {Protect.Bridges, "/v1/bridges", true},
        {Protect.LinkStations, "/v1/link-stations", true},
        {Protect.Users, "/v1/users", false},
        {Protect.IdentityUsers, "/v1/ulp-users", false},
        {Protect.ExternalArmProfiles, "/v1/external/arm-profiles", true}
      ] do
    describe inspect(mod) do
      @mod mod
      @path path

      test "list/1" do
        client = assert_request("GET", @path, &assert(&1.query_string == ""))
        assert {:ok, _} = @mod.list(client)
      end

      test "get/2" do
        client = assert_request("GET", @path <> "/x-1")
        assert {:ok, _} = @mod.get(client, "x-1")
      end

      test "get/2 rejects a traversal id" do
        assert_raise ArgumentError, fn -> @mod.get(error_client(500), "../nvrs") end
      end

      if update? do
        test "update/3" do
          client = assert_request_with_body("PATCH", @path <> "/x-1", %{"name" => "n"})
          assert {:ok, _} = @mod.update(client, "x-1", %{name: "n"})
        end
      end

      test "surfaces ApiError on 500" do
        assert {:error, %UnifiApi.ApiError{status: 500}} = @mod.list(error_client(500))
      end
    end
  end

  describe "Sirens actions" do
    test "play/3" do
      client = assert_request_with_body("POST", "/v1/sirens/s-1/play", %{"duration" => 10})
      assert {:ok, _} = Protect.Sirens.play(client, "s-1", %{duration: 10})
    end

    test "play/2 defaults to an empty body" do
      client = assert_request_with_body("POST", "/v1/sirens/s-1/play", %{})
      assert {:ok, _} = Protect.Sirens.play(client, "s-1")
    end

    test "stop/2" do
      client = assert_request_with_body("POST", "/v1/sirens/s-1/stop", %{})
      assert {:ok, _} = Protect.Sirens.stop(client, "s-1")
    end

    test "test_sound/2" do
      client = assert_request_with_body("POST", "/v1/sirens/s-1/test-sound", %{})
      assert {:ok, _} = Protect.Sirens.test_sound(client, "s-1")
    end
  end

  describe "Speakers actions" do
    test "test_sound/3" do
      client = assert_request_with_body("POST", "/v1/speakers/sp-1/test-sound", %{"volume" => 5})
      assert {:ok, _} = Protect.Speakers.test_sound(client, "sp-1", %{volume: 5})
    end

    test "stop_siren/2" do
      client = assert_request_with_body("POST", "/v1/speakers/sp-1/stop-siren", %{})
      assert {:ok, _} = Protect.Speakers.stop_siren(client, "sp-1")
    end
  end

  describe "outputs" do
    test "Relays.activate_output/4" do
      client =
        assert_request_with_body("POST", "/v1/relays/r-1/outputs/2/activate", %{"d" => 1})

      assert {:ok, _} = Protect.Relays.activate_output(client, "r-1", 2, %{d: 1})
    end

    test "AlarmHubs.trigger_output/3" do
      client = assert_request_with_body("POST", "/v1/alarm-hubs/h-1/outputs/0/trigger", %{})
      assert {:ok, _} = Protect.AlarmHubs.trigger_output(client, "h-1", 0)
    end

    test "rejects a negative output id" do
      assert_raise FunctionClauseError, fn ->
        Protect.Relays.activate_output(error_client(500), "r-1", -3)
      end

      assert_raise FunctionClauseError, fn ->
        Protect.AlarmHubs.trigger_output(error_client(500), "h-1", -1)
      end
    end
  end

  describe "ArmProfiles" do
    test "list/1" do
      client = assert_request("GET", "/v1/arm-profiles")
      assert {:ok, _} = Protect.ArmProfiles.list(client)
    end

    test "create/2" do
      client = assert_request_with_body("POST", "/v1/arm-profiles", %{"name" => "Night"})
      assert {:ok, _} = Protect.ArmProfiles.create(client, %{name: "Night"})
    end

    test "update/3" do
      client = assert_request_with_body("PATCH", "/v1/arm-profiles/p-1", %{"name" => "Away"})
      assert {:ok, _} = Protect.ArmProfiles.update(client, "p-1", %{name: "Away"})
    end

    test "delete/2" do
      client = assert_request("DELETE", "/v1/arm-profiles/p-1")
      assert {:ok, _} = Protect.ArmProfiles.delete(client, "p-1")
    end

    test "set_current/2" do
      client =
        assert_request_with_body("PATCH", "/v1/arm-profiles/settings", %{"armProfileId" => "p-1"})

      assert {:ok, _} = Protect.ArmProfiles.set_current(client, "p-1")
    end

    test "enable/1" do
      client = assert_request_with_body("POST", "/v1/arm-profiles/enable", %{})
      assert {:ok, _} = Protect.ArmProfiles.enable(client)
    end

    test "disable/1" do
      client = assert_request_with_body("POST", "/v1/arm-profiles/disable", %{})
      assert {:ok, _} = Protect.ArmProfiles.disable(client)
    end

    test "surfaces ApiError on 500" do
      assert {:error, %UnifiApi.ApiError{status: 500}} =
               Protect.ArmProfiles.enable(error_client(500))
    end
  end

  describe "ExternalArmProfiles" do
    test "create/2" do
      client = assert_request_with_body("POST", "/v1/external/arm-profiles", %{"name" => "P"})
      assert {:ok, _} = Protect.ExternalArmProfiles.create(client, %{name: "P"})
    end

    test "delete/2" do
      client = assert_request("DELETE", "/v1/external/arm-profiles/e-1")
      assert {:ok, _} = Protect.ExternalArmProfiles.delete(client, "e-1")
    end

    test "arm/2" do
      client = assert_request_with_body("POST", "/v1/external/arm-profiles/e-1/actions/arm", %{})
      assert {:ok, _} = Protect.ExternalArmProfiles.arm(client, "e-1")
    end

    test "disarm/2" do
      client =
        assert_request_with_body("POST", "/v1/external/arm-profiles/e-1/actions/disarm", %{})

      assert {:ok, _} = Protect.ExternalArmProfiles.disarm(client, "e-1")
    end
  end

  describe "AlarmManager" do
    test "send_webhook/2" do
      client = assert_request_with_body("POST", "/v1/alarm-manager/webhook/front-door", %{})
      assert {:ok, _} = Protect.AlarmManager.send_webhook(client, "front-door")
    end

    test "send_webhook/2 rejects a traversal trigger id" do
      assert_raise ArgumentError, fn ->
        Protect.AlarmManager.send_webhook(error_client(500), "../x")
      end
    end

    test "surfaces ApiError on 500" do
      assert {:error, %UnifiApi.ApiError{status: 500}} =
               Protect.AlarmManager.send_webhook(error_client(500), "t")
    end
  end

  describe "POS" do
    test "ingest_transaction/3" do
      client =
        assert_request_with_body("POST", "/v1/pos/cameras/cam-1/transactions", %{"t" => "1"})

      assert {:ok, _} = Protect.POS.ingest_transaction(client, "cam-1", %{t: "1"})
    end

    test "surfaces ApiError on 500" do
      assert {:error, %UnifiApi.ApiError{status: 500}} =
               Protect.POS.ingest_transaction(error_client(500), "cam-1", %{})
    end
  end

  describe "Files" do
    test "list/2" do
      client = assert_request("GET", "/v1/files/animations")
      assert {:ok, _} = Protect.Files.list(client, "animations")
    end

    test "upload/4 sends a multipart file part" do
      client =
        test_client(fn conn ->
          assert conn.method == "POST"
          assert conn.request_path == @base <> "/v1/files/animations"
          [ct] = Plug.Conn.get_req_header(conn, "content-type")
          assert ct =~ "multipart/form-data"
          {:ok, raw, conn} = Plug.Conn.read_body(conn)
          assert raw =~ ~s(name="file"; filename="intro.gif")
          assert raw =~ "content-type: image/gif"
          assert raw =~ "GIF89a-bytes"
          Req.Test.json(conn, %{"ok" => true})
        end)

      assert {:ok, _} =
               Protect.Files.upload(client, "animations", "GIF89a-bytes",
                 filename: "intro.gif",
                 content_type: "image/gif"
               )
    end

    test "upload/4 requires :filename and :content_type" do
      assert_raise KeyError, fn ->
        Protect.Files.upload(error_client(500), "animations", "x", filename: "a.gif")
      end
    end

    test "surfaces ApiError on 500" do
      assert {:error, %UnifiApi.ApiError{status: 500}} =
               Protect.Files.list(error_client(500), "animations")
    end
  end

  describe "Info" do
    test "surfaces ApiError on 500" do
      assert {:error, %UnifiApi.ApiError{status: 500}} = Protect.Info.get(error_client(500))
    end
  end
end
