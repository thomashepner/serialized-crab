defmodule SerializedCrab.Config do
  @moduledoc "Key/value configuration store for app-wide settings like the move date."
  alias SerializedCrab.Repo
  alias SerializedCrab.Config.Entry

  def get(key) when is_binary(key) do
    case Repo.get(Entry, key) do
      nil -> nil
      %Entry{value: v} -> v
    end
  end

  def put(key, value) when is_binary(key) and is_binary(value) do
    Repo.insert!(
      %Entry{key: key, value: value},
      on_conflict: {:replace, [:value]},
      conflict_target: :key
    )

    :ok
  end

  def put_move_date(%Date{} = date) do
    put("move_date", Date.to_iso8601(date))
  end

  def get_move_date do
    case get("move_date") do
      nil -> nil
      iso -> Date.from_iso8601!(iso)
    end
  end
end
