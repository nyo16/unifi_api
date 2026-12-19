defmodule UnifiApi.Protect.AlarmManager do
  @moduledoc """
  UniFi Protect API — Alarm Manager webhook trigger.

  Covers:

    * `POST /v1/alarm-manager/webhook/{id}`
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Fires the Alarm Manager webhook trigger (`POST /v1/alarm-manager/webhook/{id}`).

  `trigger_id` is the user-defined string an alarm is configured with; only
  alarms with the same ID fire. It is interpolated into the path, so it must
  pass `UnifiApi.Client.validate_id!/1` — keep it to URL-safe characters
  (letters, digits, `-`, `_`); anything else raises `ArgumentError`.

  ## Examples

      {:ok, _} = UnifiApi.Protect.AlarmManager.send_webhook(client, "front-door")
  """
  @spec send_webhook(Req.Request.t(), String.t()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def send_webhook(client, trigger_id) do
    Client.post(client, "#{prefix(client)}/v1/alarm-manager/webhook/#{id!(trigger_id)}", %{})
  end
end
