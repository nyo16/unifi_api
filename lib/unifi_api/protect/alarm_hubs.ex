defmodule UnifiApi.Protect.AlarmHubs do
  @moduledoc """
  UniFi Protect API — alarm hub management.

  Covers:

    * `GET /v1/alarm-hubs`
    * `GET /v1/alarm-hubs/{id}`
    * `PATCH /v1/alarm-hubs/{id}`
    * `POST /v1/alarm-hubs/{id}/outputs/{outputId}/trigger`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists all alarm hubs (`GET /v1/alarm-hubs`). The response is a bare JSON array holding
  every item; the endpoint is not paginated.

  ## Examples

      {:ok, items} = UnifiApi.Protect.AlarmHubs.list(client)
  """
  @spec list(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client) do
    Client.get(client, "#{prefix(client)}/v1/alarm-hubs")
  end

  @doc """
  Gets a alarm hub by ID (`GET /v1/alarm-hubs/{id}`).

  ## Examples

      {:ok, item} = UnifiApi.Protect.AlarmHubs.get(client, id)
  """
  @spec get(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, id) do
    Client.get(client, "#{prefix(client)}/v1/alarm-hubs/#{id!(id)}")
  end

  @doc """
  Updates a alarm hub (`PATCH /v1/alarm-hubs/{id}`). The body is passed through as-is.

  ## Examples

      {:ok, item} = UnifiApi.Protect.AlarmHubs.update(client, id, %{name: "New name"})
  """
  @spec update(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, id, body) do
    Client.patch(client, "#{prefix(client)}/v1/alarm-hubs/#{id!(id)}", body)
  end

  @doc """
  Triggers an alarm hub output (`POST /v1/alarm-hubs/{id}/outputs/{outputId}/trigger`).

  `output_id` must be a non-negative integer. The optional body is passed
  through as-is.

  ## Examples

      {:ok, _} = UnifiApi.Protect.AlarmHubs.trigger_output(client, id, 0)
  """
  @spec trigger_output(Req.Request.t(), String.t(), non_neg_integer(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  # `output_id` is a path segment that never passes through
  # `Client.validate_id!/1` (that check is binary-only), so this guard is
  # the boundary that keeps an untrusted value out of URL composition
  # (CWE-22 / OWASP A03).
  def trigger_output(client, id, output_id, body \\ %{})
      when is_integer(output_id) and output_id >= 0 do
    Client.post(
      client,
      "#{prefix(client)}/v1/alarm-hubs/#{id!(id)}/outputs/#{output_id}/trigger",
      body
    )
  end
end
