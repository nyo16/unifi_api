defmodule UnifiApi.Protect.ExternalArmProfiles do
  @moduledoc """
  UniFi Protect API — external arm profiles.

  Covers:

    * `GET /v1/external/arm-profiles`
    * `GET /v1/external/arm-profiles/{id}`
    * `POST /v1/external/arm-profiles`
    * `PATCH /v1/external/arm-profiles/{id}`
    * `DELETE /v1/external/arm-profiles/{id}`
    * `POST /v1/external/arm-profiles/{id}/actions/arm`
    * `POST /v1/external/arm-profiles/{id}/actions/disarm`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all external arm profiles (`GET /v1/external/arm-profiles`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.ExternalArmProfiles.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/external/arm-profiles")
  end

  @doc """
  Gets a external arm profile by ID (`GET /v1/external/arm-profiles/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.ExternalArmProfiles.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/external/arm-profiles/#{id!(id)}")
  end

  @doc """
  Creates an external arm profile (`POST /v1/external/arm-profiles`). The body is passed through as-is.

  ## Examples

      {:ok, profile} = UnifiApi.Protect.ExternalArmProfiles.create(client, %{name: "Alarm panel"})
  """
  @spec create(Req.Request.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def create(client, body) do
    Client.post(client, "#{prefix(client)}/v1/external/arm-profiles", body)
  end

  @doc """
  Updates a external arm profile (`PATCH /v1/external/arm-profiles/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.ExternalArmProfiles.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/external/arm-profiles/#{id!(id)}", body)
  end

  @doc """
  Deletes an external arm profile (`DELETE /v1/external/arm-profiles/{id}`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ExternalArmProfiles.delete(client, id)
  """
  @spec delete(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def delete(client, id) do
    Client.delete(client, "#{prefix(client)}/v1/external/arm-profiles/#{id!(id)}")
  end

  @doc """
  Arms an external arm profile (`POST /v1/external/arm-profiles/{id}/actions/arm`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ExternalArmProfiles.arm(client, id)
  """
  @spec arm(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def arm(client, id) do
    Client.post(client, "#{prefix(client)}/v1/external/arm-profiles/#{id!(id)}/actions/arm", %{})
  end

  @doc """
  Disarms an external arm profile (`POST /v1/external/arm-profiles/{id}/actions/disarm`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ExternalArmProfiles.disarm(client, id)
  """
  @spec disarm(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def disarm(client, id) do
    Client.post(
      client,
      "#{prefix(client)}/v1/external/arm-profiles/#{id!(id)}/actions/disarm",
      %{}
    )
  end
end
