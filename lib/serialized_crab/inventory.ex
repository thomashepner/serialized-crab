defmodule SerializedCrab.Inventory do
  @moduledoc "Context for managing items in the move inventory."
  import Ecto.Query
  alias SerializedCrab.{Repo, Activity}
  alias SerializedCrab.Inventory.Item

  def list_items do
    Item
    |> order_by([i], desc: i.updated_at)
    |> Repo.all()
  end

  def get_item!(id), do: Repo.get!(Item, id)

  def change_item(%Item{} = item, attrs \\ %{}) do
    Item.changeset(item, attrs)
  end

  def create_item(attrs) do
    with {:ok, item} <- %Item{} |> Item.changeset(attrs) |> Repo.insert() do
      Activity.bump_today()
      {:ok, item}
    end
  end

  def update_item(%Item{} = item, attrs) do
    with {:ok, item} <- item |> Item.changeset(attrs) |> Repo.update() do
      Activity.bump_today()
      {:ok, item}
    end
  end

  def delete_item(%Item{} = item) do
    with {:ok, item} <- Repo.delete(item) do
      Activity.bump_today()
      {:ok, item}
    end
  end

  def mark_sold(%Item{} = item, sold_price_cents) when is_integer(sold_price_cents) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    update_item(item, %{
      status: :sold,
      sold_price_cents: sold_price_cents,
      sold_at: now
    })
  end

  def change_decision(%Item{} = item, decision) when is_atom(decision) do
    update_item(item, %{decision: decision})
  end
end
