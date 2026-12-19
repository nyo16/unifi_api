defmodule UnifiApi.Protect.Bridges do
  @moduledoc """
  UniFi Protect API — bridge management.

  Covers:

    * `GET /v1/bridges`
    * `GET /v1/bridges/{id}`
    * `PATCH /v1/bridges/{id}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all bridges (`GET /v1/bridges`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.Bridges.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/bridges")
  end

  @doc """
  Gets a bridge by ID (`GET /v1/bridges/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.Bridges.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/bridges/#{id!(id)}")
  end

  @doc """
  Updates a bridge (`PATCH /v1/bridges/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.Bridges.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/bridges/#{id!(id)}", body)
  end
end
