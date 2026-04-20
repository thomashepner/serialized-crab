defmodule SerializedCrabWeb.Router do
  use SerializedCrabWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {SerializedCrabWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", SerializedCrabWeb do
    pipe_through :browser

    live "/", DashboardLive

    live "/inventory", InventoryLive.Index, :index
    live "/inventory/new", InventoryLive.Index, :new
    live "/inventory/:id/edit", InventoryLive.Index, :edit
    live "/inventory/:id/sold", InventoryLive.Index, :sold

    live "/tasks", TaskLive.Index, :index
    live "/tasks/new", TaskLive.Index, :new
    live "/tasks/:id/edit", TaskLive.Index, :edit
  end

  # Other scopes may use custom stacks.
  # scope "/api", SerializedCrabWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard in development
  if Application.compile_env(:serialized_crab, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: SerializedCrabWeb.Telemetry
    end
  end
end
