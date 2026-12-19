defmodule UnifiApi.Protect.Info do
  @moduledoc """
  UniFi Protect API — application info.

  Covers:

    * `GET /v1/meta/info`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Returns Protect application information such as `applicationVersion` (`GET /v1/meta/info`).

  ## Examples

      {:ok, info} = UnifiApi.Protect.Info.get(client)
  """
  @spec get(Req.Request.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def get(client) do
    Client.get(client, "#{prefix(client)}/v1/meta/info")
  end
end
