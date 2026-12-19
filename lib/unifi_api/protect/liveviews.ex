defmodule UnifiApi.Protect.Liveviews do
  @moduledoc """
  UniFi Protect API — liveview management.

  Lists configured liveview layouts for Protect viewports.

  ## Response fields

    * `id`, `modelKey`, `name`
    * `isDefault`, `isGlobal`, `owner`
    * `layout` — grid layout (1-26)
    * `slots` — list of `%{cameras, cycleMode, cycleInterval}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists liveviews.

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

      {:ok, liveviews} = UnifiApi.Protect.Liveviews.list(client)

      # Find the default liveview
      default = Enum.find(liveviews, & &1["isDefault"])
  """
  @spec list(Req.Request.t(), keyword()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, opts \\ []) do
    opts = Keyword.validate!(opts, [:params, :raw])

    Client.get(client, "#{prefix(client)}/v1/liveviews", opts)
  end

  @doc """
  Gets a specific liveview by ID.

  ## Examples

      {:ok, liveview} = UnifiApi.Protect.Liveviews.get(client, liveview_id)
      liveview["name"]   # => "All Cameras"
      liveview["layout"] # => 4
  """
  @spec get(Req.Request.t(), String.t()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/liveviews/#{id!(id)}")
  end

  @doc """
  Creates a liveview (`POST /v1/liveviews`).

  ## Examples

      {:ok, liveview} = UnifiApi.Protect.Liveviews.create(client, %{
        name: "Entrances",
        isDefault: false,
        isGlobal: true,
        layout: 4,
        slots: [%{cameras: [camera_id], cycleMode: "time", cycleInterval: 10}]
      })
  """
  @spec create(Req.Request.t(), map()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def create(client, body) do
    Client.post(client, "#{prefix(client)}/v1/liveviews", body)
  end

  @doc """
  Updates a liveview (`PATCH /v1/liveviews/{id}`).

  ## Examples

      {:ok, liveview} = UnifiApi.Protect.Liveviews.update(client, liveview_id, %{name: "Lobby"})
  """
  @spec update(Req.Request.t(), String.t(), map()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/liveviews/#{id!(id)}", body)
  end
end
