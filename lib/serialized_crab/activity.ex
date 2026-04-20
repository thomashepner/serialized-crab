defmodule SerializedCrab.Activity do
  @moduledoc "Daily activity log — records write-path events and computes a streak."
  import Ecto.Query
  alias SerializedCrab.Repo
  alias SerializedCrab.Activity.Log

  def bump_today do
    today = Date.utc_today() |> Date.to_iso8601()

    Ecto.Adapters.SQL.query!(
      Repo,
      "INSERT INTO activity_logs (date, event_count) VALUES (?, 1) " <>
        "ON CONFLICT(date) DO UPDATE SET event_count = event_count + 1",
      [today]
    )

    :ok
  end

  def current_streak(today \\ Date.utc_today()) do
    dates =
      Log
      |> where([l], l.date <= ^today)
      |> order_by([l], desc: l.date)
      |> select([l], l.date)
      |> Repo.all()

    count_consecutive(dates, today, 0)
  end

  defp count_consecutive([], _expected, count), do: count

  defp count_consecutive([date | rest], expected, count) do
    if Date.compare(date, expected) == :eq do
      count_consecutive(rest, Date.add(expected, -1), count + 1)
    else
      count
    end
  end
end
