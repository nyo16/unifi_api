defmodule UnifiApi.Protect.Lights do
  @moduledoc """
  UniFi Protect API — light management.

  Lists Protect smart floodlight devices.

  ## Response fields

    * `id`, `modelKey`, `name`, `mac`
    * `state` — `"CONNECTED"`, `"CONNECTING"`, or `"DISCONNECTED"`
    * `isDark`, `isLightOn`, `lastMotion`
    * `lightModeSettings` — `%{mode, enableAt}`
    * `lightDeviceSettings` — `%{isIndicatorEnabled, pirDuration, pirSensitivity, ledLevel}`
    * `camera` — associated camera ID
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists lights.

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

      {:ok, lights} = UnifiApi.Protect.Lights.list(client)

      # Find lights that are currently on
      on_lights = Enum.filter(lights, & &1["isLightOn"])
  """
  @spec list(Req.Request.t(), keyword()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, opts \\ []) do
    opts = Keyword.validate!(opts, [:params, :raw])

    Client.get(client, "#{prefix(client)}/v1/lights", opts)
  end

  @doc """
  Gets a specific light by ID.

  ## Examples

      {:ok, light} = UnifiApi.Protect.Lights.get(client, light_id)
      light["name"]  # => "Garage Flood"
      light["state"] # => "CONNECTED"
  """
  @spec get(Req.Request.t(), String.t()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/lights/#{id!(id)}")
  end

  @doc """
  Updates light settings.

  ## Examples

      {:ok, _} = UnifiApi.Protect.Lights.update(client, light_id, %{
        name: "Garage Flood",
        lightDeviceSettings: %{ledLevel: 4, pirSensitivity: 80}
      })
  """
  @spec update(Req.Request.t(), String.t(), map()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/lights/#{id!(id)}", body)
  end
end
