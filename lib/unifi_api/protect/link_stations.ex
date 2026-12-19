defmodule UnifiApi.Protect.LinkStations do
  @moduledoc """
  UniFi Protect API — link station management.

  Covers:

    * `GET /v1/link-stations`
    * `GET /v1/link-stations/{id}`
    * `PATCH /v1/link-stations/{id}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all link stations (`GET /v1/link-stations`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.LinkStations.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/link-stations")
  end

  @doc """
  Gets a link station by ID (`GET /v1/link-stations/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.LinkStations.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/link-stations/#{id!(id)}")
  end

  @doc """
  Updates a link station (`PATCH /v1/link-stations/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.LinkStations.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/link-stations/#{id!(id)}", body)
  end
end
