defmodule ContextBot.Repo.Migrations.CreateApiBudgetEntries do
  use Ecto.Migration

  @kinds ~w(research continuation repair retry)
  @states ~w(reserved sent settled indeterminate)

  def change do
    execute """
            CREATE TABLE "api_budget_entries" (
              "id" INTEGER PRIMARY KEY AUTOINCREMENT,
              "attempt_key" TEXT NOT NULL,
              "invocation_id" INTEGER NOT NULL CONSTRAINT "api_budget_entries_invocation_id_fkey" REFERENCES "invocations"("id") ON DELETE CASCADE,
              "budget_date" TEXT NOT NULL,
              "kind" TEXT NOT NULL CONSTRAINT "api_budget_entries_kind_check" CHECK (kind IN (#{quoted_values(@kinds)})),
              "reserved_microdollars" INTEGER NOT NULL CONSTRAINT "api_budget_entries_reserved_nonnegative_check" CHECK (reserved_microdollars >= 0),
              "settled_microdollars" INTEGER CONSTRAINT "api_budget_entries_settled_range_check" CHECK (settled_microdollars IS NULL OR (settled_microdollars >= 0 AND settled_microdollars <= reserved_microdollars)),
              "state" TEXT NOT NULL CONSTRAINT "api_budget_entries_state_check" CHECK (state IN (#{quoted_values(@states)})),
              "usage" TEXT,
              "pricing_version" TEXT,
              "sent_at" TEXT,
              "response_recorded_at" TEXT,
              "inserted_at" TEXT NOT NULL,
              "updated_at" TEXT NOT NULL
            )
            """,
            """
            DROP TABLE "api_budget_entries"
            """

    create unique_index(:api_budget_entries, [:attempt_key])
    create index(:api_budget_entries, [:budget_date, :state])
    create index(:api_budget_entries, [:invocation_id])
  end

  defp quoted_values(values), do: Enum.map_join(values, ", ", &"'#{&1}'")
end
