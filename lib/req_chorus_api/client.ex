defmodule ReqChorusApi.Client do
  @moduledoc """
  The core client struct for the Chorus Pro API.

  Holds credentials and token state. Use `new/2` or `new/4` to build a client,
  then pass it to the `auth/1` function before calling any API function.

  ## Example

      client =
        ReqChorusApi.Client.new("client_id", "client_secret",
          tech_username: "user",
          tech_password: "pass"
        )

      {:ok, authenticated_client} = ReqChorusApi.auth(client)
  """

  alias ReqChorusApi.Constants

  @enforce_keys [:client_id, :client_secret]
  defstruct [
    :client_id,
    :client_secret,
    :tech_username,
    :tech_password,
    :token,
    :token_expires_at,
    sandbox: true
  ]

  @type t :: %__MODULE__{
          client_id: String.t(),
          client_secret: String.t(),
          tech_username: String.t() | nil,
          tech_password: String.t() | nil,
          token: String.t() | nil,
          token_expires_at: DateTime.t() | nil,
          sandbox: boolean()
        }

  @doc """
  Creates a new client.

  ## Options

  - `:tech_username` - Technical user login (required for most API calls)
  - `:tech_password` - Technical user password (required for most API calls)
  - `:sandbox` - Use the sandbox environment (default: `true`)

  ## Example

      client = ReqChorusApi.Client.new("client_id", "client_secret",
        tech_username: "user",
        tech_password: "pass",
        sandbox: false
      )
  """
  @spec new(String.t(), String.t(), keyword()) :: t()
  def new(client_id, client_secret, opts \\ []) do
    %__MODULE__{
      client_id: client_id,
      client_secret: client_secret,
      tech_username: Keyword.get(opts, :tech_username),
      tech_password: Keyword.get(opts, :tech_password),
      sandbox: Keyword.get(opts, :sandbox, true)
    }
  end

  @doc """
  Returns the base auth URL for the client environment.
  """
  @spec auth_url(t()) :: String.t()
  def auth_url(%__MODULE__{sandbox: true}), do: Constants.auth_sandbox_url()
  def auth_url(%__MODULE__{sandbox: false}), do: Constants.auth_production_url()

  @doc """
  Returns the base API URL for the client environment.
  """
  @spec api_url(t()) :: String.t()
  def api_url(%__MODULE__{sandbox: true}), do: Constants.api_sandbox_url()
  def api_url(%__MODULE__{sandbox: false}), do: Constants.api_production_url()

  @doc """
  Returns `true` if the client token has expired or is absent.
  """
  @spec token_expired?(t()) :: boolean()
  def token_expired?(%__MODULE__{token: nil}), do: true
  def token_expired?(%__MODULE__{token_expires_at: nil}), do: true

  def token_expired?(%__MODULE__{token_expires_at: expires_at}) do
    DateTime.compare(expires_at, DateTime.utc_now()) == :lt
  end

  @doc """
  Returns the base64-encoded `tech_username:tech_password` credential string.
  Raises `ReqChorusApi.Error` if the credentials are not set.
  """
  @spec cpro_account(t()) :: String.t()
  def cpro_account(%__MODULE__{tech_username: u, tech_password: p})
      when not is_nil(u) and not is_nil(p) do
    Base.encode64("#{u}:#{p}")
  end

  def cpro_account(%__MODULE__{}) do
    raise ReqChorusApi.Error,
      message: "tech_username and tech_password are required for this operation"
  end

  @doc """
  Builds the HTTP headers for authenticated API requests.
  Raises `ReqChorusApi.Error` if the token is missing.
  """
  @spec build_headers(t()) :: map()
  def build_headers(%__MODULE__{token: nil}) do
    raise ReqChorusApi.Error,
      message:
        "No token available. Call ReqChorusApi.auth/1 first to obtain an access token."
  end

  def build_headers(%__MODULE__{} = client) do
    %{
      "cpro-account" => cpro_account(client),
      "Authorization" => "Bearer #{client.token}",
      "Content-Type" => "application/json"
    }
  end
end
