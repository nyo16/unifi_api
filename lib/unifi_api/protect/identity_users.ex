defmodule UnifiApi.Protect.IdentityUsers do
  @moduledoc """
  UniFi Protect API — UniFi Identity (ULP) user management.

  Covers:

    * `GET /v1/ulp-users`
    * `GET /v1/ulp-users/{id}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all UniFi Identity (ULP) users (`GET /v1/ulp-users`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.IdentityUsers.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/ulp-users")
  end

  @doc """
  Gets a UniFi Identity (ULP) user by ID (`GET /v1/ulp-users/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.IdentityUsers.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/ulp-users/#{id!(id)}")
  end
end
