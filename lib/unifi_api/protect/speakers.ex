defmodule UnifiApi.Protect.Speakers do
  @moduledoc """
  UniFi Protect API — speaker management.

  Covers:

    * `GET /v1/speakers`
    * `GET /v1/speakers/{id}`
    * `PATCH /v1/speakers/{id}`
    * `POST /v1/speakers/{id}/test-sound`
    * `POST /v1/speakers/{id}/stop-siren`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all speakers (`GET /v1/speakers`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.Speakers.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/speakers")
  end

  @doc """
  Gets a speaker by ID (`GET /v1/speakers/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.Speakers.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/speakers/#{id!(id)}")
  end

  @doc """
  Updates a speaker (`PATCH /v1/speakers/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.Speakers.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/speakers/#{id!(id)}", body)
  end

  @doc """
  Plays the speaker's test sound (`POST /v1/speakers/{id}/test-sound`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.Speakers.test_sound(client, id)
  """
  @spec test_sound(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def test_sound(client, id, body \\ %{}) do
    Client.post(client, "#{prefix(client)}/v1/speakers/#{id!(id)}/test-sound", body)
  end

  @doc """
  Stops a siren playing on the speaker (`POST /v1/speakers/{id}/stop-siren`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.Speakers.stop_siren(client, id)
  """
  @spec stop_siren(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def stop_siren(client, id) do
    Client.post(client, "#{prefix(client)}/v1/speakers/#{id!(id)}/stop-siren", %{})
  end
end
