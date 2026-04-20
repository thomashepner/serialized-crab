defmodule SerializedCrab.Dashboard do
  @moduledoc "Aggregate reads for the motivational dashboard."
  import Ecto.Query
  alias SerializedCrab.{Repo, Activity, Config}
  alias SerializedCrab.Inventory.Item
  alias SerializedCrab.Planning.Task

  def countdown(today \\ Date.utc_today()) do
    case Config.get_move_date() do
      nil -> nil
      move_date -> Date.diff(move_date, today)
    end
  end

  def inventory_progress do
    result =
      Item
      |> select([i], %{
        total: count(i.id),
        decided:
          sum(fragment("CASE WHEN ? != 'undecided' THEN 1 ELSE 0 END", i.decision))
      })
      |> Repo.one()

    %{total: result.total || 0, decided: result.decided || 0}
  end

  def task_progress do
    result =
      Task
      |> select([t], %{
        total: count(t.id),
        done: sum(fragment("CASE WHEN ? = 'done' THEN 1 ELSE 0 END", t.status))
      })
      |> Repo.one()

    %{total: result.total || 0, done: result.done || 0}
  end

  def money_totals do
    projected =
      Item
      |> where([i], i.decision == :sell and i.status != :gone)
      |> select([i], coalesce(sum(i.resale_price_cents), 0))
      |> Repo.one()

    sold =
      Item
      |> where([i], i.status == :sold)
      |> select([i], coalesce(sum(i.sold_price_cents), 0))
      |> Repo.one()

    %{projected_cents: projected || 0, sold_cents: sold || 0}
  end

  def streak, do: Activity.current_streak()

  def summary do
    %{
      countdown: countdown(),
      inventory: inventory_progress(),
      tasks: task_progress(),
      money: money_totals(),
      streak: streak()
    }
  end
end
