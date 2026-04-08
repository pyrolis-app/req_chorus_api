defmodule ReqChorusApi.Constants do
  @moduledoc """
  Constants for the Chorus Pro API (piste.gouv.fr).
  """

  @auth_sandbox_url "https://sandbox-oauth.piste.gouv.fr/api/oauth/token"
  @auth_production_url "https://oauth.piste.gouv.fr/api/oauth/token"
  @api_sandbox_url "https://sandbox-api.piste.gouv.fr"
  @api_production_url "https://api.piste.gouv.fr"

  def auth_sandbox_url, do: @auth_sandbox_url
  def auth_production_url, do: @auth_production_url
  def api_sandbox_url, do: @api_sandbox_url
  def api_production_url, do: @api_production_url

  defmodule SyntaxFlux do
    @moduledoc """
    Syntax flux constants used when depositing invoice flows via `deposer_flux/4`.

    | Key | Description |
    |-----|-------------|
    | `in_dp_e1_ubl_invoice/0` | UBL Invoice EN16931 |
    | `in_dp_e1_cii_16b/0` | CII 16B EN16931 |
    | `in_dp_e2_ubl_invoice_min/0` | UBL Invoice minimum |
    | `in_dp_e2_cpp_facture_min/0` | CPP Facture minimum |
    | `in_dp_e2_cii_min_16b/0` | CII minimum 16B |
    | `in_dp_e2_cii_facturx/0` | CII Factur-X (default) |
    | `in_dp_e2_cii_min/0` | CII minimum |
    | `in_dp_e2_pes_facture_min/0` | PES Facture minimum |
    | `in_dp_pdfarchive_ubl_invoice_mug/0` | PDF/A3 UBL MUG |
    | `in_dp_pdfarchive_cii_mug/0` | PDF/A3 CII MUG |
    | `in_dp_e1_cii/0` | CII EN16931 |
    | `in_dp_e1_pes_facture/0` | PES Facture EN16931 |
    | `in_dp_e1_xcbl/0` | xCBL EN16931 |
    """

    def in_dp_e1_ubl_invoice, do: "IN_DP_E1_UBL_INVOICE"
    def in_dp_e1_cii_16b, do: "IN_DP_E1_CII_16B"
    def in_dp_e2_ubl_invoice_min, do: "IN_DP_E2_UBL_INVOICE_MIN"
    def in_dp_e2_cpp_facture_min, do: "IN_DP_E2_CPP_FACTURE_MIN"
    def in_dp_e2_cii_min_16b, do: "IN_DP_E2_CII_MIN_16B"
    def in_dp_e2_cii_facturx, do: "IN_DP_E2_CII_FACTURX"
    def in_dp_e2_cii_min, do: "IN_DP_E2_CII_MIN"
    def in_dp_e2_pes_facture_min, do: "IN_DP_E2_PES_FACTURE_MIN"
    def in_dp_pdfarchive_ubl_invoice_mug, do: "IN_DP_PDFARCHIVE_UBL_INVOICE_MUG"
    def in_dp_pdfarchive_cii_mug, do: "IN_DP_PDFARCHIVE_CII_MUG"
    def in_dp_e1_cii, do: "IN_DP_E1_CII"
    def in_dp_e1_pes_facture, do: "IN_DP_E1_PES_FACTURE"
    def in_dp_e1_xcbl, do: "IN_DP_E1_XCBL"
  end
end
