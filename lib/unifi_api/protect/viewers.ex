defmodule UnifiApi.Protect.Viewers do
  @moduledoc """
  UniFi Protect API — viewer management.

  List, view, and update Protect viewport devices.

  ## Response fields

    * `id`, `modelKey`, `name`, `mac`
    * `state` — `"CONNECTED"`, `"CONNECTING"`, or `"DISCONNECTED"`
    * `liveview` — the assigned liveview ID
    * `streamLimit` — max concurrent streams
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists viewers.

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

      {:ok, viewers} = UnifiApi.Protect.Viewers.list(client)
  """
  @spec list(Req.Request.t(), keyword()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, opts \\ []) do
    opts = Keyword.validate!(opts, [:params, :raw])

    Client.get(client, "#{prefix(client)}/v1/viewers", opts)
  end

  @doc """
  Gets a specific viewer by ID.

  ## Examples

      {:ok, viewer} = UnifiApi.Protect.Viewers.get(client, viewer_id)
      viewer["name"]  # => "Office Display"
      viewer["state"] # => "CONNECTED"
  """
  @spec get(Req.Request.t(), String.t()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/viewers/#{id!(id)}")
  end

  @doc """
  Updates viewer settings.

  ## Examples

      {:ok, _} = UnifiApi.Protect.Viewers.update(client, viewer_id, %{
        liveview: liveview_id
      })
  """
  @spec update(Req.Request.t(), String.t(), map()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/viewers/#{id!(id)}", body)
  end
end
