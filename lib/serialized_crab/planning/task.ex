defmodule SerializedCrab.Planning.Task do
  use Ecto.Schema
  import Ecto.Changeset

  @statuses [:todo, :doing, :done, :blocked]
  @categories ~w(Visa Logistics Packing Admin Pets Housing Finances)

  schema "tasks" do
    field :title, :string
    field :category, :string
    field :due_date, :date
    field :status, Ecto.Enum, values: @statuses, default: :todo
    field :notes, :string
    field :completed_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  def statuses, do: @statuses
  def categories, do: @categories

  def changeset(task, attrs) do
    task
    |> cast(attrs, [:title, :category, :due_date, :status, :notes, :completed_at])
    |> validate_required([:title])
  end
end
