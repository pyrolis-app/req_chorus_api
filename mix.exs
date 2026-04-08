defmodule ReqChorusApi.MixProject do
  use Mix.Project

  def project do
    [
      app: :req_chorus_api,
      version: "0.1.0",
      elixir: "~> 1.14",
      start_permanent: Mix.env() == :prod,
      description: "An unofficial Elixir client for the Chorus Pro API (piste.gouv.fr), built with Req",
      package: package(),
      deps: deps(),
      docs: docs()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{
        "GitHub" => "https://github.com/pyrolis-app/req_chorus_api",
        "Python reference" => "https://github.com/cnfilms/chorus-api"
      }
    ]
  end

  defp docs do
    [
      main: "ReqChorusApi",
      extras: ["README.md"]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:req, "~> 0.5"},
      {:ex_doc, "~> 0.31", only: :dev, runtime: false}
    ]
  end
end
