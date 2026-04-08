defmodule ReqChorusApiTest do
  use ExUnit.Case, async: true

  alias ReqChorusApi.Client

  describe "Client.new/3" do
    test "creates a client with required fields" do
      client = Client.new("my_id", "my_secret")
      assert client.client_id == "my_id"
      assert client.client_secret == "my_secret"
      assert client.sandbox == true
      assert client.token == nil
    end

    test "accepts optional tech credentials and sandbox option" do
      client =
        Client.new("id", "secret",
          tech_username: "user",
          tech_password: "pass",
          sandbox: false
        )

      assert client.tech_username == "user"
      assert client.tech_password == "pass"
      assert client.sandbox == false
    end
  end

  describe "Client.token_expired?/1" do
    test "returns true when token is nil" do
      client = Client.new("id", "secret")
      assert Client.token_expired?(client) == true
    end

    test "returns true when token_expires_at is nil" do
      client = %Client{Client.new("id", "secret") | token: "tok", token_expires_at: nil}
      assert Client.token_expired?(client) == true
    end

    test "returns true when token has expired" do
      past = DateTime.add(DateTime.utc_now(), -3600, :second)
      client = %Client{Client.new("id", "secret") | token: "tok", token_expires_at: past}
      assert Client.token_expired?(client) == true
    end

    test "returns false when token is still valid" do
      future = DateTime.add(DateTime.utc_now(), 3600, :second)
      client = %Client{Client.new("id", "secret") | token: "tok", token_expires_at: future}
      assert Client.token_expired?(client) == false
    end
  end

  describe "Client.auth_url/1 and Client.api_url/1" do
    test "uses sandbox URLs when sandbox: true" do
      client = Client.new("id", "secret", sandbox: true)
      assert Client.auth_url(client) =~ "sandbox"
      assert Client.api_url(client) =~ "sandbox"
    end

    test "uses production URLs when sandbox: false" do
      client = Client.new("id", "secret", sandbox: false)
      refute Client.auth_url(client) =~ "sandbox"
      refute Client.api_url(client) =~ "sandbox"
    end
  end

  describe "Client.cpro_account/1" do
    test "returns base64 of user:pass" do
      client = Client.new("id", "secret", tech_username: "user", tech_password: "pass")
      assert Client.cpro_account(client) == Base.encode64("user:pass")
    end

    test "raises when credentials are missing" do
      client = Client.new("id", "secret")

      assert_raise ReqChorusApi.Error, fn ->
        Client.cpro_account(client)
      end
    end
  end

  describe "Client.build_headers/1" do
    test "raises when token is nil" do
      client = Client.new("id", "secret", tech_username: "u", tech_password: "p")

      assert_raise ReqChorusApi.Error, fn ->
        Client.build_headers(client)
      end
    end

    test "returns headers map with valid token" do
      future = DateTime.add(DateTime.utc_now(), 3600, :second)

      client = %Client{
        Client.new("id", "secret", tech_username: "u", tech_password: "p")
        | token: "mytoken",
          token_expires_at: future
      }

      headers = Client.build_headers(client)
      assert headers["Authorization"] == "Bearer mytoken"
      assert headers["Content-Type"] == "application/json"
      assert headers["cpro-account"] == Base.encode64("u:p")
    end
  end

  describe "ReqChorusApi.get_token/1" do
    test "returns nil when not authenticated" do
      client = Client.new("id", "secret")
      assert ReqChorusApi.get_token(client) == nil
    end

    test "returns token when set" do
      future = DateTime.add(DateTime.utc_now(), 3600, :second)
      client = %Client{Client.new("id", "secret") | token: "abc123", token_expires_at: future}
      assert ReqChorusApi.get_token(client) == "abc123"
    end
  end

  describe "ReqChorusApi.auth/1" do
    test "returns same client when token is still valid" do
      future = DateTime.add(DateTime.utc_now(), 3600, :second)
      client = %Client{Client.new("id", "secret") | token: "valid", token_expires_at: future}

      assert {:ok, returned} = ReqChorusApi.auth(client)
      assert returned.token == "valid"
    end
  end

  describe "ReqChorusApi.Constants.SyntaxFlux" do
    alias ReqChorusApi.Constants.SyntaxFlux

    test "default syntax is CII Factur-X" do
      assert SyntaxFlux.in_dp_e2_cii_facturx() == "IN_DP_E2_CII_FACTURX"
    end

    test "all syntax constants return strings" do
      constants = [
        SyntaxFlux.in_dp_e1_ubl_invoice(),
        SyntaxFlux.in_dp_e1_cii_16b(),
        SyntaxFlux.in_dp_e2_ubl_invoice_min(),
        SyntaxFlux.in_dp_e2_cpp_facture_min(),
        SyntaxFlux.in_dp_e2_cii_min_16b(),
        SyntaxFlux.in_dp_e2_cii_facturx(),
        SyntaxFlux.in_dp_e2_cii_min(),
        SyntaxFlux.in_dp_e2_pes_facture_min(),
        SyntaxFlux.in_dp_pdfarchive_ubl_invoice_mug(),
        SyntaxFlux.in_dp_pdfarchive_cii_mug(),
        SyntaxFlux.in_dp_e1_cii(),
        SyntaxFlux.in_dp_e1_pes_facture(),
        SyntaxFlux.in_dp_e1_xcbl()
      ]

      for c <- constants do
        assert is_binary(c)
      end
    end
  end

  describe "ReqChorusApi.Error" do
    test "can be raised and caught" do
      assert_raise ReqChorusApi.Error, fn ->
        raise ReqChorusApi.Error, message: "test error"
      end
    end

    test "message/1 includes status when present" do
      err = %ReqChorusApi.Error{message: "failed", status: 401, body: "Unauthorized"}
      assert Exception.message(err) =~ "401"
      assert Exception.message(err) =~ "failed"
    end
  end
end
