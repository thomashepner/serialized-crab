defmodule SerializedCrabWeb.DashboardLive do
  use SerializedCrabWeb, :live_view
  alias SerializedCrab.Dashboard
  alias SerializedCrab.Config

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page, :dashboard)
     |> assign(:page_title, "Dashboard")
     |> assign_summary()}
  end

  defp assign_summary(socket) do
    socket
    |> assign(:summary, Dashboard.summary())
    |> assign(:move_date, Config.get_move_date())
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} page={@page}>
      <.header>
        Dashboard
        <:subtitle>Countdown, progress, and streak for the move to Santiago.</:subtitle>
      </.header>

      <section class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div class="rounded-lg border border-zinc-200 p-6">
          <div class="text-sm uppercase tracking-wide text-zinc-500">Countdown</div>
          <div class="mt-2 flex items-baseline gap-2">
            <span class="text-5xl font-bold text-zinc-900">
              {countdown_label(@summary.countdown)}
            </span>
            <span :if={@summary.countdown} class="text-zinc-500">days</span>
          </div>
          <div class="mt-1 text-sm text-zinc-500">
            {move_date_label(@move_date)}
          </div>
        </div>

        <div class="rounded-lg border border-zinc-200 p-6">
          <div class="text-sm uppercase tracking-wide text-zinc-500">Streak</div>
          <div class="mt-2 text-5xl font-bold text-zinc-900">
            🔥 {@summary.streak}
          </div>
          <div class="mt-1 text-sm text-zinc-500">
            consecutive days with activity
          </div>
        </div>
      </section>

      <section class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <.progress_card
          label="Items decided"
          numerator={@summary.inventory.decided}
          denominator={@summary.inventory.total}
        />
        <.progress_card
          label="Tasks done"
          numerator={@summary.tasks.done}
          denominator={@summary.tasks.total}
        />
      </section>

      <section class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <.money_card label="Projected from sales" cents={@summary.money.projected_cents} />
        <.money_card label="Sold so far" cents={@summary.money.sold_cents} />
      </section>
    </Layouts.app>
    """
  end

  attr :label, :string, required: true
  attr :numerator, :integer, required: true
  attr :denominator, :integer, required: true

  defp progress_card(assigns) do
    pct =
      if assigns.denominator > 0,
        do: round(assigns.numerator / assigns.denominator * 100),
        else: 0

    assigns = assign(assigns, :pct, pct)

    ~H"""
    <div class="rounded-lg border border-zinc-200 p-6">
      <div class="flex items-center justify-between">
        <div class="text-sm uppercase tracking-wide text-zinc-500">{@label}</div>
        <div class="text-sm text-zinc-500">{@numerator} / {@denominator}</div>
      </div>
      <div class="mt-3 h-3 w-full rounded-full bg-zinc-100 overflow-hidden">
        <div class="h-full bg-emerald-500 transition-all" style={"width: #{@pct}%"}></div>
      </div>
      <div class="mt-2 text-right text-sm text-zinc-600">{@pct}%</div>
    </div>
    """
  end

  attr :label, :string, required: true
  attr :cents, :integer, required: true

  defp money_card(assigns) do
    ~H"""
    <div class="rounded-lg border border-zinc-200 p-6">
      <div class="text-sm uppercase tracking-wide text-zinc-500">{@label}</div>
      <div class="mt-2 text-4xl font-bold text-zinc-900">
        {format_dollars(@cents)}
      </div>
    </div>
    """
  end

  defp countdown_label(nil), do: "—"
  defp countdown_label(n), do: Integer.to_string(n)

  defp move_date_label(nil), do: "Set a move date in config."
  defp move_date_label(%Date{} = d), do: "until #{Date.to_iso8601(d)}"

  defp format_dollars(cents) when is_integer(cents) do
    dollars = div(cents, 100)

    formatted =
      dollars
      |> Integer.to_string()
      |> String.reverse()
      |> String.graphemes()
      |> Enum.chunk_every(3)
      |> Enum.map_join(",", &Enum.join/1)
      |> String.reverse()

    "$" <> formatted
  end
end
