defmodule SerializedCrab.Inventory.Item do
  use Ecto.Schema
  import Ecto.Changeset

  @decisions [:undecided, :keep, :sell, :donate, :toss, :gift, :ship]
  @statuses [:pending, :listed, :sold, :gone]

  schema "items" do
    field :name, :string
    field :category, :string
    field :condition, :string
    field :retail_price_cents, :integer
    field :resale_price_cents, :integer
    field :decision, Ecto.Enum, values: @decisions, default: :undecided
    field :status, Ecto.Enum, values: @statuses, default: :pending
    field :sold_price_cents, :integer
    field :sold_at, :utc_datetime
    field :notes, :string

    timestamps(type: :utc_datetime)
  end

  def decisions, do: @decisions
  def statuses, do: @statuses

  def changeset(item, attrs) do
    item
    |> cast(attrs, [
      :name,
      :category,
      :condition,
      :retail_price_cents,
      :resale_price_cents,
      :decision,
      :status,
      :sold_price_cents,
      :sold_at,
      :notes
    ])
    |> validate_required([:name])
    |> validate_number(:retail_price_cents, greater_than_or_equal_to: 0)
    |> validate_number(:resale_price_cents, greater_than_or_equal_to: 0)
    |> validate_number(:sold_price_cents, greater_than_or_equal_to: 0)
  end
end
