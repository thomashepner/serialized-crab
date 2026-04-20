defmodule SerializedCrab.Repo.Migrations.CreateInitialSchema do
  use Ecto.Migration

  def change do
    create table(:items) do
      add :name, :string, null: false
      add :category, :string
      add :condition, :string
      add :retail_price_cents, :integer
      add :resale_price_cents, :integer
      add :decision, :string, null: false, default: "undecided"
      add :status, :string, null: false, default: "pending"
      add :sold_price_cents, :integer
      add :sold_at, :utc_datetime
      add :notes, :text

      timestamps(type: :utc_datetime)
    end

    create index(:items, [:decision])
    create index(:items, [:status])
    create index(:items, [:category])

    create table(:tasks) do
      add :title, :string, null: false
      add :category, :string
      add :due_date, :date
      add :status, :string, null: false, default: "todo"
      add :notes, :text
      add :completed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:tasks, [:due_date])
    create index(:tasks, [:status])

    create table(:activity_logs, primary_key: false) do
      add :date, :date, primary_key: true
      add :event_count, :integer, null: false, default: 0
    end

    create table(:config, primary_key: false) do
      add :key, :string, primary_key: true
      add :value, :string
    end
  end
end
