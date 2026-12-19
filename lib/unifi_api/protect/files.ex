defmodule UnifiApi.Protect.Files do
  @moduledoc """
  UniFi Protect API — device asset files.

  Covers:

    * `GET /v1/files/{fileType}`
    * `POST /v1/files/{fileType}`

  `file_type` is currently only `"animations"` per the spec; it is validated
  as a path segment but not restricted, so new types work without a release.
  """

  use UnifiApi.Resource, api: :protect

  @doc """
  Lists device asset files of a type (`GET /v1/files/{fileType}`).

  ## Examples

      {:ok, files} = UnifiApi.Protect.Files.list(client, "animations")
  """
  @spec list(Req.Request.t(), String.t()) :: {:ok, term()} | {:error, UnifiApi.Error.t()}
  def list(client, file_type) do
    Client.get(client, "#{prefix(client)}/v1/files/#{id!(file_type)}")
  end

  @doc """
  Uploads a device asset file (`POST /v1/files/{fileType}`, `multipart/form-data`).

  `data` is the file contents (binary or anything `Req`'s multipart encoder
  accepts). The spec does not name the multipart form field; this function
  sends the file in a field named `file`.

  ## Options

    * `:filename` — **required**, filename reported for the part
    * `:content_type` — **required**, one of `image/gif`, `image/jpeg`,
      `image/png`, `audio/mpeg`, `audio/mp4`, `audio/wave`, `audio/x-caf`

  ## Examples

      {:ok, file} =
        UnifiApi.Protect.Files.upload(client, "animations", File.read!("intro.gif"),
          filename: "intro.gif",
          content_type: "image/gif"
        )
  """
  @spec upload(Req.Request.t(), String.t(), iodata(), keyword()) ::
          {:ok, term()} | {:error, UnifiApi.Error.t()}
  def upload(client, file_type, data, opts) do
    opts = Keyword.validate!(opts, [:filename, :content_type])
    filename = Keyword.fetch!(opts, :filename)
    content_type = Keyword.fetch!(opts, :content_type)

    Client.post_multipart(client, "#{prefix(client)}/v1/files/#{id!(file_type)}",
      file: {data, filename: filename, content_type: content_type}
    )
  end
end
