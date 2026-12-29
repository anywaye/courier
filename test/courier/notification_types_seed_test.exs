defmodule Courier.NotificationTypesSeedTest do
  @moduledoc """
  `Courier.NotificationTypes.seed_defaults/0` is boot's upgrade path for a
  database that was seeded before `receipt`, `payment_failed` and `social_link`
  were added. A seed that only fires on an empty table leaves those databases
  permanently unable to send the newer types.

  `async: false` because seeding refreshes the VM-wide `:persistent_term` cache
  in `Courier.NotificationTypes` and these tests deliberately change the
  `notification_types` rows that cache holds. The setup saves the cache and
  restores it on exit so no later test sees sandbox-only rows.
  """

  use Courier.DataCase, async: false

  alias Courier.NotificationType
  alias Courier.NotificationTypes
  alias Courier.Repo

  @old_six ~w(account_security email_change_current email_change_new
              password_reset team_invitation welcome)
  @added_three ~w(payment_failed receipt social_link)
  @all_nine Enum.sort(@old_six ++ @added_three)

  setup do
    cache_key = {Courier.NotificationTypes, :cache}
    cached = :persistent_term.get(cache_key, nil)

    on_exit(fn ->
      case cached do
        nil -> :persistent_term.erase(cache_key)
        rows -> :persistent_term.put(cache_key, rows)
      end
    end)

    :ok
  end

  test "an empty table seeds all nine defaults" do
    Repo.delete_all(NotificationType)
    assert Repo.aggregate(NotificationType, :count, :id) == 0

    assert :ok = NotificationTypes.seed_defaults()

    rows = Repo.all(NotificationType)
    assert length(rows) == 9
    assert Enum.sort(Enum.map(rows, & &1.type)) == @all_nine
    assert Enum.sort(NotificationTypes.types()) == @all_nine
  end

  test "an existing database with the older six gains exactly the missing three" do
    for type <- @added_three do
      Repo.delete_all(from t in NotificationType, where: t.type == ^type)
    end

    old_rows =
      Repo.all(NotificationType)
      |> Map.new(&{&1.type, &1})

    assert Enum.sort(Map.keys(old_rows)) == @old_six

    welcome = Map.fetch!(old_rows, "welcome")

    {:ok, customized} =
      welcome
      |> NotificationType.changeset(%{"subject" => "A customized welcome"})
      |> Repo.update()

    old_rows = Map.put(old_rows, "welcome", customized)

    assert :ok = NotificationTypes.seed_defaults()

    rows = Repo.all(NotificationType)
    assert length(rows) == 9
    assert Enum.sort(Enum.map(rows, & &1.type)) == @all_nine

    for {type, before} <- old_rows do
      after_row = Enum.find(rows, &(&1.type == type))
      assert after_row.id == before.id
      assert after_row.subject == before.subject
      assert after_row.html_template == before.html_template
      assert after_row.text_template == before.text_template
      assert after_row.inserted_at == before.inserted_at
    end
  end

  test "re-running the seed on a complete table is a no-op" do
    before = Repo.all(NotificationType) |> Enum.sort_by(& &1.type)
    assert length(before) == 9

    assert :ok = NotificationTypes.seed_defaults()
    assert :ok = NotificationTypes.seed_defaults()

    after_rows = Repo.all(NotificationType) |> Enum.sort_by(& &1.type)
    assert after_rows == before
  end

  test "an API-created type survives seeding alongside the defaults" do
    {:ok, custom} =
      NotificationTypes.create(%{
        "type" => "tenant_notice",
        "kind" => "transactional",
        "subject" => "Notice for %{email}",
        "html_template" => "<p><%= @email %></p>",
        "text_template" => "<%= @email %>"
      })

    Repo.delete_all(from t in NotificationType, where: t.type == "social_link")

    assert :ok = NotificationTypes.seed_defaults()

    rows = Repo.all(NotificationType)
    assert length(rows) == 10
    assert Enum.sort(Enum.map(rows, & &1.type)) == Enum.sort(["tenant_notice" | @all_nine])
    assert Enum.find(rows, &(&1.type == "tenant_notice")).id == custom.id
    assert "social_link" in NotificationTypes.types()
  end
end
