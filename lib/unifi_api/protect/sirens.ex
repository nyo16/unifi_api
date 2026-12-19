defmodule UnifiApi.Protect.Sirens do
  @moduledoc """
  UniFi Protect API — siren management.

  Covers:

    * `GET /v1/sirens`
    * `GET /v1/sirens/{id}`
    * `PATCH /v1/sirens/{id}`
    * `POST /v1/sirens/{id}/play`
    * `POST /v1/sirens/{id}/stop`
    * `POST /v1/sirens/{id}/test-sound`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all sirens (`GET /v1/sirens`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.Sirens.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/sirens")
  end

  @doc """
  Gets a siren by ID (`GET /v1/sirens/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.Sirens.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/sirens/#{id!(id)}")
  end

  @doc """
  Updates a siren (`PATCH /v1/sirens/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.Sirens.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/sirens/#{id!(id)}", body)
  end

  @doc """
  Plays the siren. Body: `%{duration: 5 | 10 | 20 | 30}` (seconds) (`POST /v1/sirens/{id}/play`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.Sirens.play(client, id, %{duration: 10})
  """
  @spec play(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def play(client, id, body \\ %{}) do
    Client.post(client, "#{prefix(client)}/v1/sirens/#{id!(id)}/play", body)
  end

  @doc """
  Stops a playing siren (`POST /v1/sirens/{id}/stop`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.Sirens.stop(client, id)
  """
  @spec stop(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def stop(client, id) do
    Client.post(client, "#{prefix(client)}/v1/sirens/#{id!(id)}/stop", %{})
  end

  @doc """
  Plays the siren's test sound (`POST /v1/sirens/{id}/test-sound`).

  ## Examples

      {:ok, _} = UnifiApi.Protect.Sirens.test_sound(client, id)
  """
  @spec test_sound(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def test_sound(client, id, body \\ %{}) do
    Client.post(client, "#{prefix(client)}/v1/sirens/#{id!(id)}/test-sound", body)
  end
end
