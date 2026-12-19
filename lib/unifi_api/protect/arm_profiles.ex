defmodule UnifiApi.Protect.ArmProfiles do
  @moduledoc """
  UniFi Protect API — alarm arm profiles.

  Covers:

    * `GET /v1/arm-profiles`
    * `POST /v1/arm-profiles`
    * `PATCH /v1/arm-profiles/{id}`
    * `DELETE /v1/arm-profiles/{id}`
    * `PATCH /v1/arm-profiles/settings`
    * `POST /v1/arm-profiles/enable`
    * `POST /v1/arm-profiles/disable`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists arm profiles (`GET /v1/arm-profiles`). There is no get-by-ID endpoint.

  ## Examples

      {:ok, profiles} = UnifiApi.Protect.ArmProfiles.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/arm-profiles")
  end

  @doc """
  Creates an arm profile (`POST /v1/arm-profiles`). The body is passed through as-is.

  ## Examples

      {:ok, profile} = UnifiApi.Protect.ArmProfiles.create(client, %{name: "Night"})
  """
  @spec create(Req.Request.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def create(client, body) do
    Client.post(client, "#{prefix(client)}/v1/arm-profiles", body)
  end

  @doc """
  Updates a arm profile (`PATCH /v1/arm-profiles/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.ArmProfiles.update(client, id, %{name: "Away"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/arm-profiles/#{id!(id)}", body)
  end

  @doc """
  Deletes an arm profile (`DELETE /v1/arm-profiles/{id}`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ArmProfiles.delete(client, id)
  """
  @spec delete(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def delete(client, id) do
    Client.delete(client, "#{prefix(client)}/v1/arm-profiles/#{id!(id)}")
  end

  @doc """
  Selects the current arm profile (`PATCH /v1/arm-profiles/settings`, body `%{armProfileId: id}`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ArmProfiles.set_current(client, profile_id)
  """
  @spec set_current(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def set_current(client, arm_profile_id) do
    Client.patch(client, "#{prefix(client)}/v1/arm-profiles/settings", %{
      armProfileId: arm_profile_id
    })
  end

  @doc """
  Arms the alarm with the current arm profile (`POST /v1/arm-profiles/enable`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ArmProfiles.enable(client)
  """
  @spec enable(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def enable(client) do
    Client.post(client, "#{prefix(client)}/v1/arm-profiles/enable", %{})
  end

  @doc """
  Disarms the alarm (`POST /v1/arm-profiles/disable`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.ArmProfiles.disable(client)
  """
  @spec disable(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def disable(client) do
    Client.post(client, "#{prefix(client)}/v1/arm-profiles/disable", %{})
  end
end
