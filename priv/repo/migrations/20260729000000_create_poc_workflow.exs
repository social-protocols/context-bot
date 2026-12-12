defmodule ContextBot.Repo.Migrations.CreatePocWorkflow do
  use Ecto.Migration

  @statuses ~w(
    received
    deferred_capacity
    checking_eligibility
    ineligible
    deferred_rate
    capturing_thread
    thread_ready
    deferred_budget
    researching
    reply_ready
    publishing
    complete
    failed
  )

  @failure_categories ~w(
    invalid_input
    identity_unavailable
    rate_limited
    thread_unavailable
    provider_auth
    provider_budget
    provider_response
    publication_auth
    publication_conflict
  )

  def up do
    Oban.Migration.up(version: 14)

    # Column-level CHECKs via CREATE TABLE: ecto_sql 3.15 rejects :check on
    # add/3, and SQLite 3.45 cannot ALTER TABLE ADD CONSTRAINT.
    execute """
    CREATE TABLE "invocations" (
      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
      "invocation_uri" TEXT NOT NULL,
      "notification_cid" TEXT NOT NULL,
      "current_cid" TEXT NOT NULL,
      "actor_did" TEXT NOT NULL,
      "actor_handle" TEXT,
      "raw_notification" TEXT NOT NULL,
      "received_at" TEXT NOT NULL,
      "status" TEXT NOT NULL CONSTRAINT "invocations_status_check" CHECK (status IN (#{quoted_values(@statuses)})),
      "stage" TEXT NOT NULL CONSTRAINT "invocations_stage_check" CHECK (stage IN (#{quoted_values(@statuses)})),
      "eligibility_method" TEXT,
      "eligibility_evidence" TEXT,
      "admitted_at" TEXT,
      "defer_until" TEXT,
      "raw_thread" TEXT,
      "canonical_thread" TEXT,
      "canonical_thread_version" TEXT,
      "root_uri" TEXT,
      "root_cid" TEXT,
      "anthropic_messages" TEXT,
      "anthropic_responses" TEXT DEFAULT '[]' NOT NULL,
      "anthropic_attempt_sequence" INTEGER DEFAULT 0 NOT NULL,
      "anthropic_usage" TEXT,
      "selected_reply" TEXT,
      "reply_validation" TEXT,
      "reply_rkey" TEXT,
      "reply_record" TEXT,
      "reply_uri" TEXT,
      "reply_cid" TEXT,
      "failure_category" TEXT CONSTRAINT "invocations_failure_category_check" CHECK (failure_category IS NULL OR failure_category IN (#{quoted_values(@failure_categories)})),
      "failure_detail" TEXT,
      "completed_at" TEXT,
      "inserted_at" TEXT NOT NULL,
      "updated_at" TEXT NOT NULL
    )
    """

    create unique_index(:invocations, [:invocation_uri, :notification_cid])
    create unique_index(:invocations, [:reply_rkey])
    create index(:invocations, [:status])
    create index(:invocations, [:defer_until])
    create index(:invocations, [:actor_did])
    create index(:invocations, [:admitted_at])
  end

  def down do
    drop table(:invocations)
    Oban.Migration.down(version: 1)
  end

  defp quoted_values(values), do: Enum.map_join(values, ", ", &"'#{&1}'")
end
