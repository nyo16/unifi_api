defmodule UnifiApi.Network.Wifi do
  @moduledoc """
  UniFi Network API — WiFi broadcasts.

  Manages WiFi SSID configurations on a site.

  Endpoints: `GET|POST /v1/sites/{siteId}/wifi/broadcasts` and
  `GET|PUT|DELETE /v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}`.
  """

  use UnifiApi.Resource, api: :network

  @doc """
  Lists all WiFi broadcasts (SSIDs) on a site.

  ## Options

  Supports pagination: `:offset`, `:limit`, `:filter`.

  ## Examples

      {:ok, ssids} = UnifiApi.Network.Wifi.list(client, site_id)
  """
  @spec list(Req.Request.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, site_id, opts \\ []) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/wifi/broadcasts",
      opts
    )
  end

  @doc """
  Returns a lazy stream that auto-paginates through all WiFi broadcasts.

  ## Error contract

  A mid-stream error does **not** raise by default: the stream halts and
  yields `{:error, %UnifiApi.StreamError{}, last_offset}` as its final
  element, so the enumerable is heterogeneous. Match the tail:

      case Enum.to_list(stream) do
        items when is_list(items) ->
          case List.last(items) do
            {:error, error, cursor} -> {:error, error, cursor}
            _ -> {:ok, items}
          end
      end

  Pass `raise_errors: true` to raise `UnifiApi.StreamError` instead.

  ## Options

    * `:limit` — items per page (default: 200)
    * `:filter` — UniFi filter expression
    * `:max_pages` — halt after this many successful pages (default: unbounded).
    * `:max_items` — halt once this many items have been yielded (default: unbounded).
    * `:raise_errors` — raise `UnifiApi.StreamError` on error instead of
      yielding the error tuple (default: `false`).

  ## Examples

      # The error tuple, when present, is the *last* element — never the head.
      ssids = UnifiApi.Network.Wifi.stream(client, site_id) |> Enum.to_list()

      case List.last(ssids) do
        {:error, error, offset} -> {:error, error, offset}
        _ -> {:ok, ssids}
      end

      # Or opt into raising, and the enumerable is homogeneous:
      UnifiApi.Network.Wifi.stream(client, site_id, raise_errors: true)
      |> Enum.map(& &1["name"])
  """
  @spec stream(Req.Request.t(), String.t(), keyword()) :: Enumerable.t()
  def stream(client, site_id, opts \\ []) do
    Client.stream(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/wifi/broadcasts",
      opts
    )
  end

  @doc """
  Gets a specific WiFi broadcast.

  ## Examples

      {:ok, ssid} = UnifiApi.Network.Wifi.get(client, site_id, broadcast_id)
      ssid["name"] # => "Home"
  """
  @spec get(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client, site_id, broadcast_id) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/wifi/broadcasts/#{id!(broadcast_id)}"
    )
  end

  @doc """
  Creates a WiFi broadcast.

  ## Examples

      {:ok, ssid} = UnifiApi.Network.Wifi.create(client, site_id, %{
        type: "STANDARD",
        name: "Guest",
        enabled: true
      })
  """
  @spec create(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def create(client, site_id, body) do
    Client.post(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/wifi/broadcasts", body)
  end

  @doc """
  Updates (replaces) a WiFi broadcast.

  ## Examples

      {:ok, _} = UnifiApi.Network.Wifi.update(client, site_id, broadcast_id, %{
        type: "STANDARD",
        name: "Guest",
        enabled: false
      })
  """
  @spec update(Req.Request.t(), String.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def update(client, site_id, broadcast_id, body) do
    Client.put(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/wifi/broadcasts/#{id!(broadcast_id)}",
      body
    )
  end

  @doc """
  Deletes a WiFi broadcast.

  Pass `params: [force: true]` to delete even if the broadcast is referenced.

  ## Examples

      {:ok, _} = UnifiApi.Network.Wifi.delete(client, site_id, broadcast_id)
      {:ok, _} = UnifiApi.Network.Wifi.delete(client, site_id, broadcast_id, params: [force: true])
  """
  @spec delete(Req.Request.t(), String.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def delete(client, site_id, broadcast_id, opts \\ []) do
    Client.delete(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/wifi/broadcasts/#{id!(broadcast_id)}",
      opts
    )
  end
end
