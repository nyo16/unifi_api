defmodule UnifiApi.Protect.POS do
  @moduledoc """
  UniFi Protect API — point-of-sale transaction ingestion.

  Covers:

    * `POST /v1/pos/cameras/{id}/transactions`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Ingests a point-of-sale transaction for a camera
  (`POST /v1/pos/cameras/{id}/transactions`). The body is passed through as-is.

  ## Examples

      {:ok, _} = UnifiApi.Protect.POS.ingest_transaction(client, camera_id, %{transactionId: "T-1"})
  """
  @spec ingest_transaction(Req.Request.t(), String.t(), map()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def ingest_transaction(client, camera_id, body) do
    Client.post(client, "#{prefix(client)}/v1/pos/cameras/#{id!(camera_id)}/transactions", body)
  end
end
