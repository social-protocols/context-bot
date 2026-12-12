defmodule ContextBot.Repo.Migrations.AddDryRunInvocations do
  use Ecto.Migration

  def change do
    alter table(:invocations) do
      add :target_uri, :text
      add :invocation_text, :text
    end

    # Column-level CHECK on ADD COLUMN: ecto_sql 3.15 rejects :check on add/3,
    # and SQLite 3.45 cannot ALTER TABLE ADD CONSTRAINT.
    execute """
            ALTER TABLE "invocations" ADD COLUMN "dry_run" INTEGER DEFAULT false NOT NULL CONSTRAINT "dry_run_input_check" CHECK (dry_run = 0 OR (target_uri IS NOT NULL AND length(target_uri) > 0 AND invocation_text IS NOT NULL AND length(invocation_text) > 0))
            """,
            """
            ALTER TABLE "invocations" DROP COLUMN "dry_run"
            """
  end
end
