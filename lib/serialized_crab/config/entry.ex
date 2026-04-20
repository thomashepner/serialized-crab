defmodule SerializedCrab.Config.Entry do
  use Ecto.Schema

  @primary_key {:key, :string, autogenerate: false}
  schema "config" do
    field :value, :string
  end
end
