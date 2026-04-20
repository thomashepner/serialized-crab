defmodule SerializedCrab.Activity.Log do
  use Ecto.Schema

  @primary_key {:date, :date, autogenerate: false}
  schema "activity_logs" do
    field :event_count, :integer, default: 0
  end
end
