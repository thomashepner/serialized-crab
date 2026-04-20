defmodule SerializedCrabWeb.InventoryLive.Index do
  use SerializedCrabWeb, :live_view
  alias SerializedCrab.Inventory
  alias SerializedCrab.Inventory.Item
  alias NimbleCSV.RFC4180, as: CSV

  @expected_headers ~w(name category condition retail_price resale_price decision notes)
  @preview_rows 5

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page, :inventory)
     |> assign(:page_title, "Inventory")
     |> assign(:csv_preview, nil)
     |> assign(:csv_error, nil)
     |> allow_upload(:csv, accept: ~w(.csv), max_entries: 1, max_file_size: 1_000_000)
     |> stream(:items, Inventory.list_items())}
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, apply_action(socket, socket.assigns.live_action, params)}
  end

  defp apply_action(socket, :index, _params) do
    socket |> assign(:form, nil) |> assign(:editing, nil)
  end

  defp apply_action(socket, :new, _params) do
    item = %Item{}

    socket
    |> assign(:editing, item)
    |> assign(:form, to_form(Inventory.change_item(item)))
  end

  defp apply_action(socket, :edit, %{"id" => id}) do
    item = Inventory.get_item!(id)

    socket
    |> assign(:editing, item)
    |> assign(:form, to_form(Inventory.change_item(item)))
  end

  defp apply_action(socket, :sold, %{"id" => id}) do
    item = Inventory.get_item!(id)

    socket
    |> assign(:editing, item)
    |> assign(:form, to_form(%{"sold_price_cents" => ""}, as: :sold))
  end

  @impl true
  def handle_event("validate", %{"item" => params}, socket) do
    changeset =
      socket.assigns.editing
      |> Inventory.change_item(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"item" => params}, socket) do
    save_item(socket, socket.assigns.live_action, params)
  end

  def handle_event("delete", %{"id" => id}, socket) do
    item = Inventory.get_item!(id)
    {:ok, _} = Inventory.delete_item(item)

    {:noreply,
     socket
     |> stream_delete(:items, item)
     |> put_flash(:info, "Item deleted.")}
  end

  def handle_event("change_decision", %{"id" => id, "decision" => decision}, socket) do
    decision_atom = Enum.find(Item.decisions(), &(Atom.to_string(&1) == decision))
    item = Inventory.get_item!(id)

    case Inventory.change_decision(item, decision_atom) do
      {:ok, updated} ->
        {:noreply, stream_insert(socket, :items, updated)}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Could not change decision.")}
    end
  end

  def handle_event("validate_csv", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_csv", _params, socket) do
    {:noreply, assign(socket, csv_preview: nil, csv_error: nil)}
  end

  def handle_event("preview_csv", _params, socket) do
    case consume_csv(socket) do
      {:ok, headers, rows} when headers == @expected_headers ->
        preview = Enum.take(rows, @preview_rows)

        {:noreply,
         assign(socket,
           csv_preview: %{headers: headers, preview: preview, all: rows, count: length(rows)},
           csv_error: nil
         )}

      {:ok, headers, _rows} ->
        missing = @expected_headers -- headers
        extra = headers -- @expected_headers

        msg =
          "Header mismatch. Expected: #{Enum.join(@expected_headers, ", ")}. " <>
            "Missing: #{inspect(missing)}. Unexpected: #{inspect(extra)}."

        {:noreply, assign(socket, csv_preview: nil, csv_error: msg)}

      {:error, msg} ->
        {:noreply, assign(socket, csv_preview: nil, csv_error: msg)}
    end
  end

  def handle_event("commit_csv", _params, %{assigns: %{csv_preview: %{all: rows}}} = socket) do
    {ok_count, err_count} = import_rows(rows)

    items = Inventory.list_items()

    {:noreply,
     socket
     |> assign(csv_preview: nil, csv_error: nil)
     |> stream(:items, items, reset: true)
     |> put_flash(:info, "Imported #{ok_count} item(s). #{err_count} failed.")}
  end

  def handle_event("mark_sold", %{"sold" => %{"sold_price_cents" => price_str}}, socket) do
    cents = parse_cents(price_str)

    case Inventory.mark_sold(socket.assigns.editing, cents) do
      {:ok, updated} ->
        {:noreply,
         socket
         |> stream_insert(:items, updated)
         |> put_flash(:info, "Marked sold for #{format_cents(cents)}.")
         |> push_patch(to: ~p"/inventory")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Could not mark sold.")}
    end
  end

  defp save_item(socket, :new, params) do
    case Inventory.create_item(params) do
      {:ok, item} ->
        {:noreply,
         socket
         |> stream_insert(:items, item, at: 0)
         |> put_flash(:info, "Item created.")
         |> push_patch(to: ~p"/inventory")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  defp save_item(socket, :edit, params) do
    case Inventory.update_item(socket.assigns.editing, params) do
      {:ok, item} ->
        {:noreply,
         socket
         |> stream_insert(:items, item)
         |> put_flash(:info, "Item updated.")
         |> push_patch(to: ~p"/inventory")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} page={@page}>
      <.header>
        Inventory
        <:subtitle>Items to sell, keep, donate, or ship.</:subtitle>
        <:actions>
          <.link
            patch={~p"/inventory/new"}
            class="rounded-md bg-zinc-900 px-3 py-1.5 text-sm font-medium text-white hover:bg-zinc-800"
          >
            New item
          </.link>
        </:actions>
      </.header>

      <section
        :if={@live_action in [:new, :edit]}
        class="rounded-lg border border-zinc-200 p-6 bg-zinc-50"
      >
        <h2 class="mb-3 text-sm font-semibold text-zinc-700">
          {if @live_action == :new, do: "New item", else: "Edit item"}
        </h2>
        <.form for={@form} phx-change="validate" phx-submit="save" class="space-y-3">
          <.input field={@form[:name]} label="Name" />
          <.input field={@form[:category]} label="Category" />
          <.input field={@form[:condition]} label="Condition" />
          <.input field={@form[:retail_price_cents]} label="Retail (cents)" type="number" />
          <.input field={@form[:resale_price_cents]} label="Resale (cents)" type="number" />
          <.input
            field={@form[:decision]}
            label="Decision"
            type="select"
            options={decision_options()}
          />
          <.input
            field={@form[:status]}
            label="Status"
            type="select"
            options={status_options()}
          />
          <.input field={@form[:notes]} label="Notes" type="textarea" />
          <div class="flex gap-2">
            <.button type="submit">Save</.button>
            <.link
              patch={~p"/inventory"}
              class="inline-flex items-center px-3 py-1.5 text-sm text-zinc-600 hover:text-zinc-900"
            >
              Cancel
            </.link>
          </div>
        </.form>
      </section>

      <section
        :if={@live_action == :sold}
        class="rounded-lg border border-zinc-200 p-6 bg-zinc-50"
      >
        <h2 class="mb-3 text-sm font-semibold text-zinc-700">
          Mark "{@editing.name}" sold
        </h2>
        <.form for={@form} phx-submit="mark_sold" class="flex items-end gap-2">
          <.input field={@form[:sold_price_cents]} label="Sold price ($)" />
          <.button type="submit">Confirm</.button>
          <.link
            patch={~p"/inventory"}
            class="inline-flex items-center px-3 py-2.5 text-sm text-zinc-600 hover:text-zinc-900"
          >
            Cancel
          </.link>
        </.form>
      </section>

      <section
        :if={@live_action == :index}
        class="rounded-lg border border-zinc-200 p-4"
      >
        <div class="flex items-center justify-between">
          <div>
            <h2 class="text-sm font-semibold text-zinc-700">Import CSV</h2>
            <p class="text-xs text-zinc-500">
              Headers: {Enum.join(expected_headers(), ", ")}
            </p>
          </div>
        </div>

        <form
          :if={is_nil(@csv_preview)}
          id="csv-upload-form"
          phx-change="validate_csv"
          phx-submit="preview_csv"
          class="mt-3 flex items-center gap-3"
        >
          <label
            phx-drop-target={@uploads.csv.ref}
            class="flex-1 flex items-center justify-center rounded-md border-2 border-dashed border-zinc-300 p-4 text-sm text-zinc-500 cursor-pointer hover:bg-zinc-50"
          >
            <.live_file_input upload={@uploads.csv} class="hidden" />
            <span>Drop CSV file here or click to choose</span>
          </label>
          <.button type="submit">Preview</.button>
        </form>

        <ul :if={is_nil(@csv_preview)} class="mt-2 text-xs text-zinc-500">
          <li :for={entry <- @uploads.csv.entries}>
            {entry.client_name} — {entry.progress}%
          </li>
        </ul>

        <div :if={@csv_error} class="mt-3 rounded border border-rose-300 bg-rose-50 p-3 text-sm text-rose-800">
          {@csv_error}
        </div>

        <div :if={@csv_preview} class="mt-4 space-y-3">
          <div class="text-sm text-zinc-700">
            {@csv_preview.count} row(s) parsed. Preview of first
            {min(preview_row_limit(), @csv_preview.count)}:
          </div>
          <div class="overflow-x-auto">
            <table class="text-xs border border-zinc-200">
              <thead class="bg-zinc-100">
                <tr>
                  <th :for={h <- @csv_preview.headers} class="px-2 py-1 text-left">{h}</th>
                </tr>
              </thead>
              <tbody>
                <tr :for={row <- @csv_preview.preview} class="border-t border-zinc-100">
                  <td :for={cell <- row} class="px-2 py-1">{cell}</td>
                </tr>
              </tbody>
            </table>
          </div>
          <div class="flex gap-2">
            <.button type="button" phx-click="commit_csv">Import all</.button>
            <button
              type="button"
              phx-click="cancel_csv"
              class="px-3 py-1.5 text-sm text-zinc-600 hover:text-zinc-900"
            >
              Cancel
            </button>
          </div>
        </div>
      </section>

      <.table id="items" rows={@streams.items}>
        <:col :let={{_id, item}} label="Name">{item.name}</:col>
        <:col :let={{_id, item}} label="Category">{item.category}</:col>
        <:col :let={{_id, item}} label="Decision">
          <select
            name="decision"
            phx-change="change_decision"
            phx-value-id={item.id}
            class="rounded border border-zinc-300 text-sm px-2 py-1"
          >
            <option
              :for={d <- decision_strings()}
              value={d}
              selected={Atom.to_string(item.decision) == d}
            >
              {d}
            </option>
          </select>
        </:col>
        <:col :let={{_id, item}} label="Status">{item.status}</:col>
        <:col :let={{_id, item}} label="Retail">{format_cents(item.retail_price_cents)}</:col>
        <:col :let={{_id, item}} label="Resale">{format_cents(item.resale_price_cents)}</:col>
        <:col :let={{_id, item}} label="Sold">{format_cents(item.sold_price_cents)}</:col>
        <:action :let={{_id, item}}>
          <.link patch={~p"/inventory/#{item.id}/edit"} class="text-zinc-700 hover:text-zinc-900">
            Edit
          </.link>
          <.link
            :if={item.status != :sold}
            patch={~p"/inventory/#{item.id}/sold"}
            class="text-emerald-700 hover:text-emerald-900"
          >
            Sold
          </.link>
          <.link
            phx-click={JS.push("delete", value: %{id: item.id})}
            data-confirm="Delete this item?"
            class="text-rose-700 hover:text-rose-900"
          >
            Delete
          </.link>
        </:action>
      </.table>
    </Layouts.app>
    """
  end

  defp expected_headers, do: @expected_headers
  defp preview_row_limit, do: @preview_rows

  defp decision_options,
    do: Enum.map(Item.decisions(), fn d -> {humanize(d), d} end)

  defp status_options,
    do: Enum.map(Item.statuses(), fn s -> {humanize(s), s} end)

  defp decision_strings, do: Enum.map(Item.decisions(), &Atom.to_string/1)

  defp humanize(atom), do: atom |> Atom.to_string() |> String.capitalize()

  defp format_cents(nil), do: "—"

  defp format_cents(cents) when is_integer(cents) do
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

  defp parse_cents(str) when is_binary(str) do
    cleaned = String.replace(str, ~r/[^\d.]/, "")

    case Float.parse(cleaned) do
      {f, _} -> round(f * 100)
      :error -> 0
    end
  end

  defp consume_csv(socket) do
    case uploaded_entries(socket, :csv) do
      {[_ | _], []} ->
        results =
          consume_uploaded_entries(socket, :csv, fn %{path: path}, _entry ->
            {:ok, read_csv(path)}
          end)

        case results do
          [{:ok, headers, rows}] -> {:ok, headers, rows}
          [{:error, msg}] -> {:error, msg}
          _ -> {:error, "Unexpected upload result."}
        end

      _ ->
        {:error, "No file uploaded yet."}
    end
  end

  defp read_csv(path) do
    rows =
      path
      |> File.stream!()
      |> CSV.parse_stream(skip_headers: false)
      |> Enum.to_list()

    case rows do
      [] ->
        {:error, "CSV is empty."}

      [header | data] ->
        normalized = Enum.map(header, &(&1 |> String.trim() |> String.downcase()))
        {:ok, normalized, data}
    end
  rescue
    e -> {:error, "Could not parse CSV: #{Exception.message(e)}"}
  end

  defp import_rows(rows) do
    Enum.reduce(rows, {0, 0}, fn row, {ok, err} ->
      case Inventory.create_item(row_to_attrs(row)) do
        {:ok, _} -> {ok + 1, err}
        {:error, _} -> {ok, err + 1}
      end
    end)
  end

  defp row_to_attrs([name, category, condition, retail, resale, decision, notes]) do
    %{
      "name" => String.trim(name),
      "category" => blank_to_nil(category),
      "condition" => blank_to_nil(condition),
      "retail_price_cents" => parse_cents(retail),
      "resale_price_cents" => parse_cents(resale),
      "decision" => normalize_decision(decision),
      "notes" => blank_to_nil(notes)
    }
  end

  defp row_to_attrs(_), do: %{"name" => ""}

  defp blank_to_nil(nil), do: nil

  defp blank_to_nil(str) when is_binary(str) do
    case String.trim(str) do
      "" -> nil
      s -> s
    end
  end

  defp normalize_decision(str) when is_binary(str) do
    trimmed = str |> String.trim() |> String.downcase()

    case Enum.find(Item.decisions(), &(Atom.to_string(&1) == trimmed)) do
      nil -> "undecided"
      atom -> Atom.to_string(atom)
    end
  end

  defp normalize_decision(_), do: "undecided"
end
