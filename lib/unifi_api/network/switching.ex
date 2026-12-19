defmodule UnifiApi.Network.Switching do
  @moduledoc """
  UniFi Network API — switching: LAGs, MC-LAG domains, and switch stacks.

  Read-only. Endpoints:

    * `GET /v1/sites/{siteId}/switching/lags[/{lagId}]`
    * `GET /v1/sites/{siteId}/switching/mc-lag-domains[/{mcLagDomainId}]`
    * `GET /v1/sites/{siteId}/switching/switch-stacks[/{switchStackId}]`
  """

  use UnifiApi.Resource, api: :network

  @doc """
  Lists LAGs (link aggregation groups) on a site. Returns the page envelope
  (`%{"data" => [...], "totalCount" => n, ...}`).

  ## Options

  Supports pagination: `:offset`, `:limit`, `:filter`.

  ## Examples

      {:ok, %{"data" => items}} = UnifiApi.Network.Switching.list_lags(client, site_id)
  """
  @spec list_lags(Req.Request.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list_lags(client, site_id, opts \\ []) do
    Client.get(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/lags", opts)
  end

  @doc """
  Returns a lazy stream that auto-paginates through all LAGs (link aggregation groups) on a site.

  Same error contract as `UnifiApi.Network.Clients.stream/3`: a mid-stream
  error halts the stream with a trailing `{:error, %UnifiApi.StreamError{}, offset}`
  element unless `raise_errors: true` is passed. Accepts `:limit`, `:filter`,
  `:max_pages`, `:max_items`, `:raise_errors`.

  ## Examples

      UnifiApi.Network.Switching.stream_lags(client, site_id, raise_errors: true)
      |> Enum.to_list()
  """
  @spec stream_lags(Req.Request.t(), String.t(), keyword()) :: Enumerable.t()
  def stream_lags(client, site_id, opts \\ []) do
    Client.stream(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/lags", opts)
  end

  @doc """
  Gets a specific LAG by ID.

  ## Examples

      {:ok, item} = UnifiApi.Network.Switching.get_lag(client, site_id, id)
  """
  @spec get_lag(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get_lag(client, site_id, lag_id) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/lags/#{id!(lag_id)}"
    )
  end

  @doc """
  Lists MC-LAG domains on a site. Returns the page envelope
  (`%{"data" => [...], "totalCount" => n, ...}`).

  ## Options

  Supports pagination: `:offset`, `:limit`, `:filter`.

  ## Examples

      {:ok, %{"data" => items}} = UnifiApi.Network.Switching.list_mc_lag_domains(client, site_id)
  """
  @spec list_mc_lag_domains(Req.Request.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list_mc_lag_domains(client, site_id, opts \\ []) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/mc-lag-domains",
      opts
    )
  end

  @doc """
  Returns a lazy stream that auto-paginates through all MC-LAG domains on a site.

  Same error contract as `UnifiApi.Network.Clients.stream/3`: a mid-stream
  error halts the stream with a trailing `{:error, %UnifiApi.StreamError{}, offset}`
  element unless `raise_errors: true` is passed. Accepts `:limit`, `:filter`,
  `:max_pages`, `:max_items`, `:raise_errors`.

  ## Examples

      UnifiApi.Network.Switching.stream_mc_lag_domains(client, site_id, raise_errors: true)
      |> Enum.to_list()
  """
  @spec stream_mc_lag_domains(Req.Request.t(), String.t(), keyword()) :: Enumerable.t()
  def stream_mc_lag_domains(client, site_id, opts \\ []) do
    Client.stream(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/mc-lag-domains",
      opts
    )
  end

  @doc """
  Gets a specific MC-LAG domain by ID.

  ## Examples

      {:ok, item} = UnifiApi.Network.Switching.get_mc_lag_domain(client, site_id, id)
  """
  @spec get_mc_lag_domain(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get_mc_lag_domain(client, site_id, mc_lag_domain_id) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/mc-lag-domains/#{id!(mc_lag_domain_id)}"
    )
  end

  @doc """
  Lists switch stacks on a site. Returns the page envelope
  (`%{"data" => [...], "totalCount" => n, ...}`).

  ## Options

  Supports pagination: `:offset`, `:limit`, `:filter`.

  ## Examples

      {:ok, %{"data" => items}} = UnifiApi.Network.Switching.list_switch_stacks(client, site_id)
  """
  @spec list_switch_stacks(Req.Request.t(), String.t(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list_switch_stacks(client, site_id, opts \\ []) do
    Client.get(client, "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/switch-stacks", opts)
  end

  @doc """
  Returns a lazy stream that auto-paginates through all switch stacks on a site.

  Same error contract as `UnifiApi.Network.Clients.stream/3`: a mid-stream
  error halts the stream with a trailing `{:error, %UnifiApi.StreamError{}, offset}`
  element unless `raise_errors: true` is passed. Accepts `:limit`, `:filter`,
  `:max_pages`, `:max_items`, `:raise_errors`.

  ## Examples

      UnifiApi.Network.Switching.stream_switch_stacks(client, site_id, raise_errors: true)
      |> Enum.to_list()
  """
  @spec stream_switch_stacks(Req.Request.t(), String.t(), keyword()) :: Enumerable.t()
  def stream_switch_stacks(client, site_id, opts \\ []) do
    Client.stream(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/switch-stacks",
      opts
    )
  end

  @doc """
  Gets a specific switch stack by ID.

  ## Examples

      {:ok, item} = UnifiApi.Network.Switching.get_switch_stack(client, site_id, id)
  """
  @spec get_switch_stack(Req.Request.t(), String.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get_switch_stack(client, site_id, switch_stack_id) do
    Client.get(
      client,
      "#{prefix(client)}/v1/sites/#{id!(site_id)}/switching/switch-stacks/#{id!(switch_stack_id)}"
    )
  end
end
