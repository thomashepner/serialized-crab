defmodule SerializedCrab.Repo do
  use Ecto.Repo,
    otp_app: :serialized_crab,
    adapter: Ecto.Adapters.SQLite3
end
