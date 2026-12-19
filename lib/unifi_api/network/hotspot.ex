defmodule UnifiApi.Network.Hotspot do
  @moduledoc """
  UniFi Network API — hotspot vouchers and guests.

  Create, list, and delete guest access vouchers; list hotspot guests, end
  their access, and manage personal WiFi passwords.

  ## Endpoints

    * `/v1/sites/{siteId}/hotspot/vouchers[/{voucherId}]`
    * `/v1/sites/{siteId}/hotspot/guests[/{guestId}]`
    * `POST|DELETE /v1/sites/{siteId}/hotspot/guests/{guestId}/personal-wifi-password`

  ## Voucher fields

    * `id`, `name`, `code`
    * `createdAt`, `activatedAt`, `expiresAt`, `expired`
    * `authorizedGuestLimit`, `authorizedGuestCount`
    * `timeLimitMinutes`, `dataUsageLimitMBytes`
    * `rxRateLimitKbps`, `txRateLimitKbps`
  """

  use UnifiApi.Resource, api: :network

  @doc """
  Lists all hotspot vouchers on a site.

  ## Options

  Supports pagination: `:offset`, `:limit`, `:filter`.

  ## Examples

      {:ok, vouchers} = UnifiApi.Network.Hotspot.list_vouchers(client, site_id)
  """
  @spec list_vouchers(Req.Request.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list_vouchers(client, site_id, opts \\ []) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/vouchers",
      opts
    )
  end

  @doc """
  Gets a specific voucher by ID.

  ## Examples

      {:ok, voucher} = UnifiApi.Network.Hotspot.get_voucher(client, site_id, voucher_id)
      voucher["code"]    # => "12345-67890"
      voucher["expired"] # => false
  """
  @spec get_voucher(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get_voucher(client, site_id, voucher_id) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/vouchers/#{id!(voucher_id)}"
    )
  end

  @doc """
  Creates one or more vouchers (1-1000 at a time).

  ## Body fields

    * `count` — number of vouchers to create (1-1000, required)
    * `name` — voucher label
    * `timeLimitMinutes` — session duration
    * `authorizedGuestLimit` — max guests per voucher
    * `dataUsageLimitMBytes` — data cap
    * `rxRateLimitKbps` — download speed limit
    * `txRateLimitKbps` — upload speed limit

  ## Examples

      {:ok, vouchers} = UnifiApi.Network.Hotspot.create_vouchers(client, site_id, %{
        count: 10,
        name: "Event Pass",
        timeLimitMinutes: 1440,
        authorizedGuestLimit: 1,
        dataUsageLimitMBytes: 500,
        rxRateLimitKbps: 5000,
        txRateLimitKbps: 1000
      })
  """
  @spec create_vouchers(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def create_vouchers(client, site_id, body) do
    Client.post(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/vouchers",
      body
    )
  end

  @doc """
  Deletes the vouchers matching `filter` (required by the API).

  Filterable properties: `id`, `createdAt`, `name`, `code`,
  `authorizedGuestLimit`, `authorizedGuestCount`, `activatedAt`, `expiresAt`,
  `expired`, `timeLimitMinutes`, `dataUsageLimitMBytes`, `rxRateLimitKbps`,
  `txRateLimitKbps`.

  ## Examples

      {:ok, _} = UnifiApi.Network.Hotspot.delete_vouchers(client, site_id, "expired.eq(true)")
  """
  @spec delete_vouchers(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def delete_vouchers(client, site_id, filter) when is_binary(filter) do
    Client.delete(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/vouchers",
      filter: filter
    )
  end

  @doc """
  Deletes a specific voucher.

  ## Examples

      {:ok, _} = UnifiApi.Network.Hotspot.delete_voucher(client, site_id, voucher_id)
  """
  @spec delete_voucher(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def delete_voucher(client, site_id, voucher_id) do
    Client.delete(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/vouchers/#{id!(voucher_id)}"
    )
  end

  @doc """
  Returns a lazy stream that auto-paginates through all vouchers.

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

    * `:max_pages` — halt after this many successful pages (default: unbounded).
    * `:max_items` — halt once this many items have been yielded (default: unbounded).
    * `:raise_errors` — raise `UnifiApi.StreamError` on error instead of
      yielding the error tuple (default: `false`).

  ## Examples

      # Get all active voucher codes
      UnifiApi.Network.Hotspot.stream_vouchers(client, site_id, raise_errors: true)
      |> Stream.reject(& &1["expired"])
      |> Enum.map(& &1["code"])
  """
  @spec stream_vouchers(Req.Request.t(), String.t(), keyword()) :: Enumerable.t()
  def stream_vouchers(client, site_id, opts \\ []) do
    Client.stream(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/vouchers",
      opts
    )
  end

  # --- Guests ---

  @doc """
  Lists hotspot guests on a site. Returns the page envelope
  (`%{"data" => [...], "totalCount" => n, ...}`).

  ## Options

  Supports pagination: `:offset`, `:limit`, `:filter`.

  ## Examples

      {:ok, %{"data" => guests}} = UnifiApi.Network.Hotspot.list_guests(client, site_id)
  """
  @spec list_guests(Req.Request.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list_guests(client, site_id, opts \\ []) do
    Client.get(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/guests", opts)
  end

  @doc """
  Returns a lazy stream that auto-paginates through all hotspot guests.

  Same error contract and options as `stream_vouchers/3`.

  ## Examples

      UnifiApi.Network.Hotspot.stream_guests(client, site_id, raise_errors: true)
      |> Enum.map(& &1["macAddress"])
  """
  @spec stream_guests(Req.Request.t(), String.t(), keyword()) :: Enumerable.t()
  def stream_guests(client, site_id, opts \\ []) do
    Client.stream(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/guests", opts)
  end

  @doc """
  Gets a specific hotspot guest.

  ## Examples

      {:ok, guest} = UnifiApi.Network.Hotspot.get_guest(client, site_id, guest_id)
  """
  @spec get_guest(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get_guest(client, site_id, guest_id) do
    Client.get(client, guest_path(client, site_id, guest_id))
  end

  @doc """
  Ends network access for a hotspot guest.

  ## Examples

      {:ok, _} = UnifiApi.Network.Hotspot.unauthorize_guest(client, site_id, guest_id)
  """
  @spec unauthorize_guest(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def unauthorize_guest(client, site_id, guest_id) do
    Client.delete(client, guest_path(client, site_id, guest_id))
  end

  @doc """
  Ends network access for every guest device matching `filter` (required).

  Each call ends up to 500 devices and reports the count in
  `unauthorizedGuestDeviceCount`; repeat until it returns 0. To end a
  voucher's guests, call this before deleting the voucher.

  Filterable properties: `id`, `macAddress` (lowercase, colon-separated),
  `authorization.authorizedAt`, `authorization.expiresAt`,
  `authorization.voucherId`, `guestDetails.roomNumber`.

  ## Examples

      {:ok, %{"unauthorizedGuestDeviceCount" => n}} =
        UnifiApi.Network.Hotspot.unauthorize_guests(client, site_id,
          "guestDetails.roomNumber.eq('101')"
        )
  """
  @spec unauthorize_guests(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def unauthorize_guests(client, site_id, filter) when is_binary(filter) do
    Client.delete(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/guests",
      filter: filter
    )
  end

  @doc """
  Issues a personal WiFi password for a hotspot guest.

  ## Examples

      {:ok, pw} =
        UnifiApi.Network.Hotspot.issue_personal_wifi_password(client, site_id, guest_id)
  """
  @spec issue_personal_wifi_password(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def issue_personal_wifi_password(client, site_id, guest_id) do
    Client.post(client, guest_path(client, site_id, guest_id) <> "/personal-wifi-password", %{})
  end

  @doc """
  Revokes a hotspot guest's personal WiFi password.

  ## Examples

      {:ok, _} =
        UnifiApi.Network.Hotspot.revoke_personal_wifi_password(client, site_id, guest_id)
  """
  @spec revoke_personal_wifi_password(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def revoke_personal_wifi_password(client, site_id, guest_id) do
    Client.delete(client, guest_path(client, site_id, guest_id) <> "/personal-wifi-password")
  end

  defp guest_path(client, site_id, guest_id) do
    "#{prefix(client)}/v1/sites/#{id!(site_id)}/hotspot/guests/#{id!(guest_id)}"
  end
end
