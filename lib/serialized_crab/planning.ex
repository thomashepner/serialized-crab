defmodule SerializedCrab.Planning do
  @moduledoc "Context for managing moving tasks with due dates."
  import Ecto.Query
  alias SerializedCrab.{Repo, Activity}
  alias SerializedCrab.Planning.Task

  def list_tasks do
    Task
    |> order_by([t], asc_nulls_last: t.due_date, asc: t.inserted_at)
    |> Repo.all()
  end

  def get_task!(id), do: Repo.get!(Task, id)

  def change_task(%Task{} = task, attrs \\ %{}) do
    Task.changeset(task, attrs)
  end

  def create_task(attrs) do
    with {:ok, task} <- %Task{} |> Task.changeset(attrs) |> Repo.insert() do
      Activity.bump_today()
      {:ok, task}
    end
  end

  def update_task(%Task{} = task, attrs) do
    with {:ok, task} <- task |> Task.changeset(attrs) |> Repo.update() do
      Activity.bump_today()
      {:ok, task}
    end
  end

  def toggle_done(%Task{status: :done} = task) do
    update_task(task, %{status: :todo, completed_at: nil})
  end

  def toggle_done(%Task{} = task) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    update_task(task, %{status: :done, completed_at: now})
  end

  def delete_task(%Task{} = task) do
    with {:ok, task} <- Repo.delete(task) do
      Activity.bump_today()
      {:ok, task}
    end
  end
end
