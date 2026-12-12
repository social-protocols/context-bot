defmodule ContextBot.Repo.SchemaSnapshotTest do
  use ContextBot.DataCase, async: false

  @early_migrations [
    "priv/repo/migrations/20260729000000_create_poc_workflow.exs",
    "priv/repo/migrations/20260729001000_create_api_budget_entries.exs",
    "priv/repo/migrations/20260729003000_create_anthropic_response_envelopes.exs",
    "priv/repo/migrations/20260809000000_add_dry_run_invocations.exs"
  ]

  @rebuild_migration "priv/repo/migrations/20260903000000_add_invalid_repair_failure_category.exs"

  @expected_checks %{
    "invocations" => ~w(
      invocations_status_check
      invocations_stage_check
      invocations_failure_category_check
      dry_run_input_check
    ),
    "api_budget_entries" => ~w(
      api_budget_entries_kind_check
      api_budget_entries_reserved_nonnegative_check
      api_budget_entries_settled_range_check
      api_budget_entries_state_check
    ),
    "anthropic_response_envelopes" => ~w(
      anthropic_response_envelopes_kind_check
    )
  }

  test "fresh migrate sqlite_master keeps named CHECKs from early SQL and rebuilds" do
    live =
      Map.new(@expected_checks, fn {table, _names} ->
        {table, create_table_sql(table)}
      end)

    for {table, names} <- @expected_checks do
      sql = live[table]
      assert sql, "missing CREATE TABLE for #{table}"
      assert check_names(sql) == Enum.sort(names)
    end

    early_source =
      @early_migrations
      |> Enum.map(&File.read!/1)
      |> Enum.join("\n")

    rebuild_source = File.read!(@rebuild_migration)

    for {_table, names} <- @expected_checks, name <- names do
      assert early_source =~ name
      assert rebuild_source =~ name
    end

    assert live["invocations"] =~ "dry_run = 0"
    assert live["invocations"] =~ "invalid_repair"
    assert live["api_budget_entries"] =~ "'structure'"
    assert live["anthropic_response_envelopes"] =~ "'structure'"
  end

  defp create_table_sql(table) do
    %{rows: rows} =
      Repo.query!(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
        [table]
      )

    case rows do
      [[sql]] -> sql
      [] -> nil
    end
  end

  defp check_names(sql) do
    ~r/CONSTRAINT\s+"?([A-Za-z0-9_]+)"?\s+CHECK/i
    |> Regex.scan(sql, capture: :all_but_first)
    |> List.flatten()
    |> Enum.sort()
  end
end
