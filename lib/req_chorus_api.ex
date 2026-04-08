defmodule ReqChorusApi do
  @moduledoc """
  An unofficial Elixir client for the Chorus Pro API (piste.gouv.fr),
  inspired by the Python [chorus-api](https://github.com/cnfilms/chorus-api) package.

  Built using [Req](https://hexdocs.pm/req), the modern HTTP client for Elixir.

  ## Quick start

      # 1. Create a client
      client = ReqChorusApi.Client.new("client_id", "client_secret",
        tech_username: "tech_user",
        tech_password: "tech_pass",
        sandbox: true
      )

      # 2. Authenticate (fetches & caches an OAuth2 access token)
      {:ok, client} = ReqChorusApi.auth(client)

      # 3. Call an API function
      {:ok, response} = ReqChorusApi.health_check(client)

  All functions return `{:ok, map()}` on success or `{:error, ReqChorusApi.Error.t()}` on failure.
  """

  alias ReqChorusApi.Client

  # ---------------------------------------------------------------------------
  # Authentication
  # ---------------------------------------------------------------------------

  @doc """
  Authenticates the client using the OAuth2 client-credentials flow.

  If a valid token is already present on the client it is reused without
  making a network call.

  Returns `{:ok, authenticated_client}` or `{:error, ReqChorusApi.Error.t()}`.

  ## Example

      {:ok, client} = ReqChorusApi.auth(client)
  """
  @spec auth(Client.t()) :: {:ok, Client.t()} | {:error, ReqChorusApi.Error.t()}
  def auth(%Client{} = client) do
    if Client.token_expired?(client) do
      fetch_token(client)
    else
      {:ok, client}
    end
  end

  defp fetch_token(%Client{} = client) do
    body =
      URI.encode_query(%{
        "grant_type" => "client_credentials",
        "client_id" => client.client_id,
        "client_secret" => client.client_secret,
        "scope" => "openid"
      })

    case Req.post(Client.auth_url(client),
           body: body,
           headers: [{"content-type", "application/x-www-form-urlencoded"}]
         ) do
      {:ok, %Req.Response{status: 200, body: json}} ->
        expires_in = Map.get(json, "expires_in", 0)

        updated =
          %Client{
            client
            | token: json["access_token"],
              token_expires_at: DateTime.add(DateTime.utc_now(), expires_in, :second)
          }

        {:ok, updated}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error,
         %ReqChorusApi.Error{
           message: "Authentication failed",
           status: status,
           body: inspect(body)
         }}

      {:error, reason} ->
        {:error, %ReqChorusApi.Error{message: "HTTP request error: #{inspect(reason)}"}}
    end
  end

  @doc """
  Returns the current access token from the client, or `nil` if not yet authenticated.
  """
  @spec get_token(Client.t()) :: String.t() | nil
  def get_token(%Client{token: token}), do: token

  # ---------------------------------------------------------------------------
  # Helpers
  # ---------------------------------------------------------------------------

  defp api_post(%Client{} = client, path, payload) do
    url = Client.api_url(client) <> path
    headers = Client.build_headers(client)

    case Req.post(url, json: payload, headers: headers) do
      {:ok, %Req.Response{status: 200, body: body}} ->
        {:ok, body}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error,
         %ReqChorusApi.Error{
           message: "API call failed",
           status: status,
           body: inspect(body)
         }}

      {:error, reason} ->
        {:error, %ReqChorusApi.Error{message: "HTTP request error: #{inspect(reason)}"}}
    end
  end

  defp api_get(%Client{} = client, path) do
    url = Client.api_url(client) <> path
    headers = Client.build_headers(client)

    case Req.get(url, headers: headers) do
      {:ok, %Req.Response{status: 200, body: body}} ->
        {:ok, body}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error,
         %ReqChorusApi.Error{
           message: "API call failed",
           status: status,
           body: inspect(body)
         }}

      {:error, reason} ->
        {:error, %ReqChorusApi.Error{message: "HTTP request error: #{inspect(reason)}"}}
    end
  end

  # ---------------------------------------------------------------------------
  # Transverses
  # ---------------------------------------------------------------------------

  @doc """
  Checks the availability of the CPRO APIs.

  Returns `{:ok, map()}` where the map contains `"statusCode"`, `"statusCodeValue"`,
  and `"body"` keys.

  ## Example

      {:ok, result} = ReqChorusApi.health_check(client)
  """
  @spec health_check(Client.t()) :: {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def health_check(%Client{} = client) do
    api_get(client, "/cpro/transverses/v1/health-check")
  end

  @doc """
  Retrieves the processing report (compte rendu) for a submitted flux.

  `numero_flux_depot` is the flow deposit number (e.g. `"CPP0XXXXXXXXXXXXX"`).

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, cr} = ReqChorusApi.consulter_cr(client, "CPP0XXXXXXXXXXXXX")
  """
  @spec consulter_cr(Client.t(), String.t()) :: {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def consulter_cr(%Client{} = client, numero_flux_depot) do
    api_post(client, "/cpro/transverses/v1/consulterCR", %{
      "numeroFluxDepot" => numero_flux_depot
    })
  end

  @doc """
  Retrieves the detailed processing report for a submitted flux, including
  individual invoice errors.

  `numero_flux_depot` is the flow deposit number.

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, cr} = ReqChorusApi.consulter_cr_detaille(client, "CPP0XXXXXXXXXXXXX")
  """
  @spec consulter_cr_detaille(Client.t(), String.t()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def consulter_cr_detaille(%Client{} = client, numero_flux_depot) do
    api_post(client, "/cpro/transverses/v1/consulterCRDetaille", %{
      "numeroFluxDepot" => numero_flux_depot
    })
  end

  @doc """
  Retrieves information about a structure from INSEE by SIRET number.

  > Note: This service does not work in the sandbox/qualification environment.

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, info} = ReqChorusApi.information_siret(client, "12345678901234")
  """
  @spec information_siret(Client.t(), String.t()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def information_siret(%Client{} = client, siret_structure) do
    api_post(client, "/cpro/transverses/v1/consulter/information/siret", %{
      "siretStructure" => siret_structure
    })
  end

  @doc """
  Downloads the recipient directory (annuaire des destinataires).

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, annuaire} = ReqChorusApi.annuaire_destinataire(client)
  """
  @spec annuaire_destinataire(Client.t()) :: {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def annuaire_destinataire(%Client{} = client) do
    api_post(client, "/cpro/transverses/v1/telecharger/annuaire/destinataire", %{})
  end

  @doc """
  Retrieves the list of currency codes (devises) accepted for invoice entry.

  `code_langue` is the language code (default: `"FR"`).

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, devises} = ReqChorusApi.devises(client)
      {:ok, devises} = ReqChorusApi.devises(client, "EN")
  """
  @spec devises(Client.t(), String.t()) :: {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def devises(%Client{} = client, code_langue \\ "FR") do
    api_post(client, "/cpro/transverses/v1/recuperer/devises", %{
      "codeLangue" => code_langue
    })
  end

  # ---------------------------------------------------------------------------
  # Factures
  # ---------------------------------------------------------------------------

  @doc """
  Deposits an invoice flux (XML or PDF/A3) encoded in base64.

  ## Parameters

  - `client` – authenticated `ReqChorusApi.Client`
  - `fichier_flux` – the invoice file encoded in base64
  - `file_name` – the file name with extension (e.g. `"facture.xml"`)
  - `opts` – keyword options:
    - `:avec_signature` – whether the file is signed (default: `false`)
    - `:syntaxe_flux` – flux syntax constant (default: `"IN_DP_E2_CII_FACTURX"`).
      See `ReqChorusApi.Constants.SyntaxFlux`.

  Returns `{:ok, map()}` containing `"numeroFluxDepot"`, `"dateDepot"`,
  `"syntaxeFlux"`, `"codeRetour"`, and `"libelle"` on success.

  ## Example

      encoded = Base.encode64(File.read!("facture.xml"))

      {:ok, result} = ReqChorusApi.deposer_flux(client, encoded, "facture.xml")
  """
  @spec deposer_flux(Client.t(), String.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def deposer_flux(%Client{} = client, fichier_flux, file_name, opts \\ []) do
    avec_signature = Keyword.get(opts, :avec_signature, false)

    syntaxe_flux =
      Keyword.get(
        opts,
        :syntaxe_flux,
        ReqChorusApi.Constants.SyntaxFlux.in_dp_e2_cii_facturx()
      )

    api_post(client, "/cpro/factures/v1/deposer/flux", %{
      "idUtilisateurCourant" => 0,
      "fichierFlux" => fichier_flux,
      "nomFichier" => file_name,
      "syntaxeFlux" => syntaxe_flux,
      "avecSignature" => avec_signature
    })
  end

  @doc """
  Searches for invoices by flow deposit number.

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, factures} = ReqChorusApi.rechercher_facture(client, "CPP0XXXXXXXXXXXXX")
  """
  @spec rechercher_facture(Client.t(), String.t()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def rechercher_facture(%Client{} = client, numero_flux_depot) do
    api_post(client, "/cpro/factures/v1/rechercher/fournisseur", %{
      "numeroFluxDepot" => numero_flux_depot,
      "typeFacture" => "FACTURE"
    })
  end

  # ---------------------------------------------------------------------------
  # Structures
  # ---------------------------------------------------------------------------

  @doc """
  Searches for structures (organisations) in Chorus Pro.

  - `siret` – the SIRET number of the structure
  - `type_identifiant` – identifier type (default: `"SIRET"`)

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, structures} = ReqChorusApi.rechercher_structure(client, "12345678901234")
  """
  @spec rechercher_structure(Client.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def rechercher_structure(%Client{} = client, siret, type_identifiant \\ "SIRET") do
    api_post(client, "/cpro/structures/v1/rechercher", %{
      "structure" => %{
        "identifiantStructure" => siret,
        "typeIdentifiantStructure" => type_identifiant
      }
    })
  end

  @doc """
  Searches for services belonging to a structure.

  `id_structure` is the Chorus Pro internal structure ID.

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, services} = ReqChorusApi.rechercher_services(client, 12345)
  """
  @spec rechercher_services(Client.t(), integer() | String.t()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def rechercher_services(%Client{} = client, id_structure) do
    api_post(client, "/cpro/structures/v1/rechercher/services", %{
      "idStructure" => id_structure
    })
  end

  @doc """
  Retrieves full details about a structure.

  - `id_structure_cpp` – the Chorus Pro internal structure ID
  - `code_langue` – language code (default: `"fr"`)

  Returns `{:ok, map()}` on success.

  ## Example

      {:ok, structure} = ReqChorusApi.consulter_structure(client, 12345)
  """
  @spec consulter_structure(Client.t(), integer() | String.t(), String.t()) ::
          {:ok, map()} | {:error, ReqChorusApi.Error.t()}
  def consulter_structure(%Client{} = client, id_structure_cpp, code_langue \\ "fr") do
    api_post(client, "/cpro/structures/v1/consulter", %{
      "codeLangue" => code_langue,
      "idStructureCPP" => id_structure_cpp
    })
  end
end
