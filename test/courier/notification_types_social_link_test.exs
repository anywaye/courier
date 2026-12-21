defmodule Courier.NotificationTypesSocialLinkTest do
  @moduledoc """
  `social_link` is the proof that a social provider is being connected to an
  account that already exists. Its catalog row is seeded on boot from
  `priv/notifiers/`, so these assertions read the same row a deployment gets,
  and the bodies are rendered through the same context the send path uses.

  The OpenAPI enum assertion lives here as well: a type a generated client
  cannot name is a type no caller can send.
  """

  use ExUnit.Case, async: true

  alias Courier.NotificationTypes

  test "social_link is a seeded default with the fields its template needs" do
    assert "social_link" in NotificationTypes.types()

    type = NotificationTypes.get("social_link")
    assert type.type == "social_link"
    assert type.kind == "transactional"
    assert Enum.sort(type.required) == ~w(email provider url)
  end

  test "the templates name the provider, carry the url and ask for no password" do
    assigns = [
      greeting: "Hi,",
      email: "kaka@example.com",
      url: "https://anywaye.com/connect/github?token=abc",
      provider: "GitHub"
    ]

    for format <- [:html, :text] do
      body = NotificationTypes.render_body("social_link", format, assigns)

      assert body =~ assigns[:provider]
      assert body =~ assigns[:url]
      assert body =~ "existing account"
      refute Regex.match?(~r/password/i, body)
    end
  end

  test "the OpenAPI NotificationType enum names social_link" do
    document = File.read!(Path.expand("../../openapi.yaml", __DIR__))

    block =
      document
      |> String.split("    NotificationType:\n", parts: 2)
      |> Enum.at(1)
      |> String.split("\n\n", parts: 2)
      |> hd()

    assert [enum] = Regex.run(~r/enum: \[([^\]]+)\]/, block, capture: :all_but_first)
    assert "social_link" in String.split(enum, ~r/,\s*/)
  end
end
