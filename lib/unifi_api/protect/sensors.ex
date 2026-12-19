defmodule UnifiApi.Protect.Sensors do
  @moduledoc """
  UniFi Protect API — sensor management.

  Lists Protect sensor devices (door/window, motion, leak, etc.).

  ## Response fields

    * `id`, `modelKey`, `name`, `mac`
    * `state` — `"CONNECTED"`, `"CONNECTING"`, or `"DISCONNECTED"`
    * `mountType`, `batteryStatus`, `stats`
    * `lightSettings`, `humiditySettings`, `temperatureSettings`
    * `isOpened`, `isMotionDetected`
    * `alarmSettings`, `leakSettings`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists sensors.

  The endpoint is not paginated: the response is a bare JSON array holding
  every item, and it accepts no `offset`, `limit` or `filter` parameters.

  ## Options

  Validated with `Keyword.validate!/2` — an unknown key raises
  `ArgumentError` rather than being silently dropped. Forwarded to
  `UnifiApi.Client.get/3`:

    * `:params` — extra query params, merged verbatim
    * `:raw` — when `true`, skip JSON decoding and return the raw
      response body binary

  ## Examples

      {:ok, sensors} = UnifiApi.Protect.Sensors.list(client)

      # Find open doors/windows
      open = Enum.filter(sensors, & &1["isOpened"])

      # Check battery levels
      low_battery = Enum.filter(sensors, fn s -> s["batteryStatus"]["percentage"] < 20 end)
  """
  @spec list(Req.Request.t(), keyword()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, opts \\ []) do
    opts = Keyword.validate!(opts, [:params, :raw])

    Client.get(client, "#{prefix(client)}/v1/sensors", opts)
  end

  @doc """
  Gets a specific sensor by ID.

  ## Examples

      {:ok, sensor} = UnifiApi.Protect.Sensors.get(client, sensor_id)
      sensor["name"]  # => "Back Door"
      sensor["state"] # => "CONNECTED"
  """
  @spec get(Req.Request.t(), String.t()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/sensors/#{id!(id)}")
  end

  @doc """
  Updates sensor settings.

  ## Examples

      {:ok, _} = UnifiApi.Protect.Sensors.update(client, sensor_id, %{
        name: "Back Door Sensor",
        mountType: "door"
      })
  """
  @spec update(Req.Request.t(), String.t(), map()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/sensors/#{id!(id)}", body)
  end
end
