defmodule UnifiApi.Protect.Fobs do
  @moduledoc """
  UniFi Protect API — key fob management.

  Covers:

    * `GET /v1/fobs`
    * `GET /v1/fobs/{id}`
    * `PATCH /v1/fobs/{id}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all key fobs (`GET /v1/fobs`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.Fobs.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/fobs")
  end

  @doc """
  Gets a key fob by ID (`GET /v1/fobs/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.Fobs.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/fobs/#{id!(id)}")
  end

  @doc """
  Updates a key fob (`PATCH /v1/fobs/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.Fobs.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/fobs/#{id!(id)}", body)
  end
end
