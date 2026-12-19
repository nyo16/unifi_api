defmodule UnifiApi.Protect.Users do
  @moduledoc """
  UniFi Protect API — user management.

  Covers:

    * `GET /v1/users`
    * `GET /v1/users/{id}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all users (`GET /v1/users`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.Users.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/users")
  end

  @doc """
  Gets a user by ID (`GET /v1/users/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.Users.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/users/#{id!(id)}")
  end
end
