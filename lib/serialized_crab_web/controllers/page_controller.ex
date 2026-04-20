defmodule SerializedCrabWeb.PageController do
  use SerializedCrabWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
