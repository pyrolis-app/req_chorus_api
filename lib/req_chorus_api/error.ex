defmodule ReqChorusApi.Error do
  @moduledoc """
  Exception raised when an API call fails or the client is misconfigured.
  """

  defexception [:message, :status, :body]

  @type t :: %__MODULE__{
          message: String.t(),
          status: pos_integer() | nil,
          body: String.t() | nil
        }

  @impl true
  def exception(opts) when is_list(opts) do
    %__MODULE__{
      message: Keyword.get(opts, :message, "Chorus API error"),
      status: Keyword.get(opts, :status),
      body: Keyword.get(opts, :body)
    }
  end

  @impl true
  def message(%__MODULE__{status: nil, message: msg}), do: msg

  def message(%__MODULE__{status: status, message: msg, body: body}) do
    "HTTP #{status}: #{msg}#{if body, do: " - #{body}", else: ""}"
  end
end
