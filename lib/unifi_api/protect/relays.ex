defmodule UnifiApi.Protect.Relays do
  @moduledoc """
  UniFi Protect API — relay management.

  Covers:

    * `GET /v1/relays`
    * `GET /v1/relays/{id}`
    * `PATCH /v1/relays/{id}`
    * `POST /v1/relays/{id}/outputs/{outputId}/activate`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all relays (`GET /v1/relays`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.Relays.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/relays")
  end

  @doc """
  Gets a relay by ID (`GET /v1/relays/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.Relays.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/relays/#{id!(id)}")
  end

  @doc """
  Updates a relay (`PATCH /v1/relays/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.Relays.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/relays/#{id!(id)}", body)
  end

  @doc """
  Activates a relay output (`POST /v1/relays/{id}/outputs/{outputId}/activate`).

  `output_id` must be a non-negative integer. The optional body is passed
  through as-is.

  ## Examples

      {:ok, _} = UnifiApi.Protect.Relays.activate_output(client, id, 0)
  """
  @spec activate_output(Req.Request.t(), String.t(), non_neg_integer(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  # `output_id` is a path segment that never passes through
  # `Client.validate_id!/1` (that check is binary-only), so this guard is
  # the boundary that keeps an untrusted value out of URL composition
  # (CWE-22 / OWASP A03).
  def activate_output(client, id, output_id, body \\ %{})
      when is_integer(output_id) and output_id >= 0 do
    Client.post(
      client,
      "#{prefix(client)}/v1/relays/#{id!(id)}/outputs/#{output_id}/activate",
      body
    )
  end
end
