# req_chorus_api

An unofficial Elixir client for the **Chorus Pro API** ([piste.gouv.fr](https://piste.gouv.fr)), built with [Req](https://github.com/wojtekmach/req).

Inspired by the Python [chorus-api](https://github.com/cnfilms/chorus-api) package.

---

## Installation

Add `req_chorus_api` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:req_chorus_api, "~> 0.1"}
  ]
end
```

## Quick start

```elixir
# 1. Create a client (sandbox mode by default)
client = ReqChorusApi.Client.new("client_id", "client_secret",
  tech_username: "tech_user",
  tech_password: "tech_pass",
  sandbox: true
)

# 2. Authenticate – fetches and caches an OAuth2 access token
{:ok, client} = ReqChorusApi.auth(client)

# 3. Call API functions
{:ok, result} = ReqChorusApi.health_check(client)
```

All functions return `{:ok, map()}` on success or `{:error, ReqChorusApi.Error.t()}` on failure.

## Configuration

| Option | Type | Default | Description |
|---|---|---|---|
| `client_id` | `string` | **required** | OAuth2 client ID from piste.gouv.fr |
| `client_secret` | `string` | **required** | OAuth2 client secret |
| `tech_username` | `string` | `nil` | Technical user login (required for most API calls) |
| `tech_password` | `string` | `nil` | Technical user password |
| `sandbox` | `boolean` | `true` | Use sandbox (`true`) or production (`false`) environment |

## Authentication

```elixir
# auth/1 is idempotent – it reuses the cached token if still valid
{:ok, client} = ReqChorusApi.auth(client)

# Access the raw token string
token = ReqChorusApi.get_token(client)
```

## Transverses

### Health check

```elixir
{:ok, result} = ReqChorusApi.health_check(client)
```

### Consulter CR (processing report)

```elixir
{:ok, cr} = ReqChorusApi.consulter_cr(client, "CPP0XXXXXXXXXXXXX")
```

### Consulter CR Détaillé

```elixir
{:ok, cr} = ReqChorusApi.consulter_cr_detaille(client, "CPP0XXXXXXXXXXXXX")
```

### Information SIRET

> ⚠️ This service does not work in the sandbox/qualification environment.

```elixir
{:ok, info} = ReqChorusApi.information_siret(client, "12345678901234")
```

### Annuaire destinataire

```elixir
{:ok, annuaire} = ReqChorusApi.annuaire_destinataire(client)
```

### Devises (currencies)

```elixir
{:ok, devises} = ReqChorusApi.devises(client)
# With a specific language
{:ok, devises} = ReqChorusApi.devises(client, "EN")
```

## Factures (invoices)

### Deposer flux

Deposits an invoice flow (XML or PDF/A3) encoded in base64.

```elixir
encoded = Base.encode64(File.read!("facture.xml"))

{:ok, result} = ReqChorusApi.deposer_flux(client, encoded, "facture.xml")

# With options
{:ok, result} = ReqChorusApi.deposer_flux(client, encoded, "facture.xml",
  syntaxe_flux: ReqChorusApi.Constants.SyntaxFlux.in_dp_e1_ubl_invoice(),
  avec_signature: false
)
```

#### Syntax flux constants

| Constant | Value |
|---|---|
| `SyntaxFlux.in_dp_e2_cii_facturx/0` | `IN_DP_E2_CII_FACTURX` *(default)* |
| `SyntaxFlux.in_dp_e1_ubl_invoice/0` | `IN_DP_E1_UBL_INVOICE` |
| `SyntaxFlux.in_dp_e1_cii_16b/0` | `IN_DP_E1_CII_16B` |
| `SyntaxFlux.in_dp_e2_ubl_invoice_min/0` | `IN_DP_E2_UBL_INVOICE_MIN` |
| `SyntaxFlux.in_dp_e2_cpp_facture_min/0` | `IN_DP_E2_CPP_FACTURE_MIN` |
| `SyntaxFlux.in_dp_e2_cii_min_16b/0` | `IN_DP_E2_CII_MIN_16B` |
| `SyntaxFlux.in_dp_e2_cii_min/0` | `IN_DP_E2_CII_MIN` |
| `SyntaxFlux.in_dp_e2_pes_facture_min/0` | `IN_DP_E2_PES_FACTURE_MIN` |
| `SyntaxFlux.in_dp_pdfarchive_ubl_invoice_mug/0` | `IN_DP_PDFARCHIVE_UBL_INVOICE_MUG` |
| `SyntaxFlux.in_dp_pdfarchive_cii_mug/0` | `IN_DP_PDFARCHIVE_CII_MUG` |
| `SyntaxFlux.in_dp_e1_cii/0` | `IN_DP_E1_CII` |
| `SyntaxFlux.in_dp_e1_pes_facture/0` | `IN_DP_E1_PES_FACTURE` |
| `SyntaxFlux.in_dp_e1_xcbl/0` | `IN_DP_E1_XCBL` |

### Rechercher facture

```elixir
{:ok, factures} = ReqChorusApi.rechercher_facture(client, "CPP0XXXXXXXXXXXXX")
```

## Structures

### Rechercher structure

```elixir
{:ok, structures} = ReqChorusApi.rechercher_structure(client, "12345678901234")
# Custom identifier type
{:ok, structures} = ReqChorusApi.rechercher_structure(client, "12345678901234", "SIRET")
```

### Rechercher services

```elixir
{:ok, services} = ReqChorusApi.rechercher_services(client, 12345)
```

### Consulter structure

```elixir
{:ok, structure} = ReqChorusApi.consulter_structure(client, 12345)
# With language
{:ok, structure} = ReqChorusApi.consulter_structure(client, 12345, "fr")
```

## Error handling

All functions that call the API return `{:ok, map()}` or `{:error, %ReqChorusApi.Error{}}`.

```elixir
case ReqChorusApi.health_check(client) do
  {:ok, result} ->
    IO.inspect(result)

  {:error, %ReqChorusApi.Error{status: status, message: msg}} ->
    IO.puts("Error #{status}: #{msg}")
end
```

The `ReqChorusApi.Error` exception struct has the following fields:

| Field | Description |
|---|---|
| `message` | Human-readable error message |
| `status` | HTTP status code (or `nil` for non-HTTP errors) |
| `body` | Raw response body (or `nil`) |

## Etat courant flux (flow states)

| Code | Description |
|---|---|
| `IN_RECU` | The flux has been received by Chorus Pro |
| `IN_TRAITE_SE_CPP` | The file has arrived in the Chorus Pro exchange system |
| `IN_EN_ATTENTE_TRAITEMENT_CPP` | The flux is in the waiting queue |
| `IN_EN_COURS_TRAITEMENT_CPP` | The flux is being processed |
| `IN_INCIDENTE` | The flux was not processed by the exchange system |
| `IN_REJETE` | The flux was processed but rejected due to errors |
| `IN_EN_ATTENTE_RETRAITEMENT_CPP` | The flux has been blocked and is awaiting manual reprocessing |
| `IN_INTEGRE` | The flux has been processed and fully integrated into Chorus Pro |
| `IN_INTEGRE_PARTIEL` | Partial rejection – only correct invoices were integrated |

## License

MIT