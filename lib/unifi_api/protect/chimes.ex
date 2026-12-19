defmodule UnifiApi.Protect.Chimes do
  @moduledoc """
  UniFi Protect API — chime management.

  Lists Protect chime devices (doorbell chimes).

  ## Response fields

    * `id`, `modelKey`, `name`, `mac`
    * `state` — `"CONNECTED"`, `"CONNECTING"`, or `"DISCONNECTED"`
    * `cameraIds` — list of associated doorbell camera IDs
    * `ringSettings` — list of `%{cameraId, repeatTimes, ringtoneId, volume}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists chimes.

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

      {:ok, chimes} = UnifiApi.Protect.Chimes.list(client)
  """
  @spec list(Req.Request.t(), keyword()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, opts \\ []) do
    opts = Keyword.validate!(opts, [:params, :raw])

    Client.get(client, "#{prefix(client)}/v1/chimes", opts)
  end

  @doc """
  Gets a specific chime by ID.

  ## Examples

      {:ok, chime} = UnifiApi.Protect.Chimes.get(client, chime_id)
      chime["name"]  # => "Front Door Chime"
      chime["state"] # => "CONNECTED"
  """
  @spec get(Req.Request.t(), String.t()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/chimes/#{id!(id)}")
  end

  @doc """
  Updates chime settings.

  ## Examples

      {:ok, _} = UnifiApi.Protect.Chimes.update(client, chime_id, %{
        name: "Front Door Chime",
        ringSettings: [%{ringtoneId: "default", volume: 80}]
      })
  """
  @spec update(Req.Request.t(), String.t(), map()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/chimes/#{id!(id)}", body)
  end
end
