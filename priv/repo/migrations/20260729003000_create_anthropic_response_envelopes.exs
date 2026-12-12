defmodule ContextBot.Repo.Migrations.CreateAnthropicResponseEnvelopes do
  use Ecto.Migration

  @kinds ~w(research continuation repair retry)

  def change do
    alter table(:api_budget_entries) do
      add :research_claim_token, :text
    end

    create index(:api_budget_entries, [:research_claim_token])

    execute """
            CREATE TABLE "anthropic_response_envelopes" (
              "id" INTEGER PRIMARY KEY AUTOINCREMENT,
              "invocation_id" INTEGER NOT NULL CONSTRAINT "anthropic_response_envelopes_invocation_id_fkey" REFERENCES "invocations"("id") ON DELETE CASCADE,
              "budget_entry_id" INTEGER CONSTRAINT "anthropic_response_envelopes_budget_entry_id_fkey" REFERENCES "api_budget_entries"("id") ON DELETE CASCADE,
              "attempt_key" TEXT,
              "kind" TEXT CONSTRAINT "anthropic_response_envelopes_kind_check" CHECK (kind IS NULL OR kind IN (#{quoted_values(@kinds)})),
              "status" INTEGER,
              "metadata_blob" BLOB NOT NULL,
              "raw_body" BLOB NOT NULL,
              "received_at" TEXT,
              "duration_ms" INTEGER,
              "storage_bytes" INTEGER NOT NULL,
              "inserted_at" TEXT NOT NULL,
              "updated_at" TEXT NOT NULL
            )
            """,
            """
            DROP TABLE "anthropic_response_envelopes"
            """

    create unique_index(:anthropic_response_envelopes, [:budget_entry_id])
    create unique_index(:anthropic_response_envelopes, [:attempt_key])
    create index(:anthropic_response_envelopes, [:invocation_id, :id])
  end

  defp quoted_values(values), do: Enum.map_join(values, ", ", &"'#{&1}'")
end
