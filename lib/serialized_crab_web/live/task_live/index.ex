defmodule SerializedCrabWeb.TaskLive.Index do
  use SerializedCrabWeb, :live_view
  alias SerializedCrab.Planning
  alias SerializedCrab.Planning.Task

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page, :tasks)
     |> assign(:page_title, "Tasks")
     |> assign(:today, Date.utc_today())
     |> stream(:tasks, Planning.list_tasks())}
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, apply_action(socket, socket.assigns.live_action, params)}
  end

  defp apply_action(socket, :index, _params) do
    socket |> assign(:form, nil) |> assign(:editing, nil)
  end

  defp apply_action(socket, :new, _params) do
    task = %Task{}

    socket
    |> assign(:editing, task)
    |> assign(:form, to_form(Planning.change_task(task)))
  end

  defp apply_action(socket, :edit, %{"id" => id}) do
    task = Planning.get_task!(id)

    socket
    |> assign(:editing, task)
    |> assign(:form, to_form(Planning.change_task(task)))
  end

  @impl true
  def handle_event("validate", %{"task" => params}, socket) do
    changeset =
      socket.assigns.editing
      |> Planning.change_task(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"task" => params}, socket) do
    save_task(socket, socket.assigns.live_action, params)
  end

  def handle_event("toggle_done", %{"id" => id}, socket) do
    task = Planning.get_task!(id)

    case Planning.toggle_done(task) do
      {:ok, updated} ->
        {:noreply, stream_insert(socket, :tasks, updated)}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Could not toggle.")}
    end
  end

  def handle_event("delete", %{"id" => id}, socket) do
    task = Planning.get_task!(id)
    {:ok, _} = Planning.delete_task(task)

    {:noreply,
     socket
     |> stream_delete(:tasks, task)
     |> put_flash(:info, "Task deleted.")}
  end

  defp save_task(socket, :new, params) do
    case Planning.create_task(params) do
      {:ok, task} ->
        {:noreply,
         socket
         |> stream_insert(:tasks, task, at: 0)
         |> put_flash(:info, "Task created.")
         |> push_patch(to: ~p"/tasks")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  defp save_task(socket, :edit, params) do
    case Planning.update_task(socket.assigns.editing, params) do
      {:ok, task} ->
        {:noreply,
         socket
         |> stream_insert(:tasks, task)
         |> put_flash(:info, "Task updated.")
         |> push_patch(to: ~p"/tasks")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} page={@page}>
      <.header>
        Tasks
        <:subtitle>Moving timeline with due dates.</:subtitle>
        <:actions>
          <.link
            patch={~p"/tasks/new"}
            class="rounded-md bg-zinc-900 px-3 py-1.5 text-sm font-medium text-white hover:bg-zinc-800"
          >
            New task
          </.link>
        </:actions>
      </.header>

      <section
        :if={@live_action in [:new, :edit]}
        class="rounded-lg border border-zinc-200 p-6 bg-zinc-50"
      >
        <h2 class="mb-3 text-sm font-semibold text-zinc-700">
          {if @live_action == :new, do: "New task", else: "Edit task"}
        </h2>
        <.form for={@form} phx-change="validate" phx-submit="save" class="space-y-3">
          <.input field={@form[:title]} label="Title" />
          <.input
            field={@form[:category]}
            label="Category"
            type="select"
            prompt="—"
            options={Task.categories()}
          />
          <.input field={@form[:due_date]} label="Due date" type="date" />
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
              patch={~p"/tasks"}
              class="inline-flex items-center px-3 py-1.5 text-sm text-zinc-600 hover:text-zinc-900"
            >
              Cancel
            </.link>
          </div>
        </.form>
      </section>

      <ul id="tasks" phx-update="stream" class="space-y-2">
        <li
          :for={{dom_id, task} <- @streams.tasks}
          id={dom_id}
          class={[
            "flex items-center gap-3 rounded-lg border p-3",
            task.status == :done && "bg-zinc-50 border-zinc-200 text-zinc-400",
            task.status != :done && overdue?(task, @today) && "border-rose-300 bg-rose-50",
            task.status != :done && !overdue?(task, @today) && "border-zinc-200"
          ]}
        >
          <input
            type="checkbox"
            checked={task.status == :done}
            phx-click={JS.push("toggle_done", value: %{id: task.id})}
            class="size-5 accent-emerald-600 cursor-pointer"
          />
          <div class="flex-1">
            <div class={[
              "font-medium",
              task.status == :done && "line-through"
            ]}>
              {task.title}
            </div>
            <div class="mt-0.5 text-xs text-zinc-500 flex gap-2">
              <span :if={task.category}>{task.category}</span>
              <span :if={task.due_date}>· due {Date.to_iso8601(task.due_date)}</span>
              <span :if={task.status not in [:todo, :done]}>· {task.status}</span>
            </div>
          </div>
          <.link patch={~p"/tasks/#{task.id}/edit"} class="text-sm text-zinc-600 hover:text-zinc-900">
            Edit
          </.link>
          <.link
            phx-click={JS.push("delete", value: %{id: task.id})}
            data-confirm="Delete this task?"
            class="text-sm text-rose-700 hover:text-rose-900"
          >
            Delete
          </.link>
        </li>
      </ul>
    </Layouts.app>
    """
  end

  defp status_options, do: Enum.map(Task.statuses(), fn s -> {humanize(s), s} end)

  defp humanize(atom), do: atom |> Atom.to_string() |> String.capitalize()

  defp overdue?(%Task{due_date: nil}, _today), do: false
  defp overdue?(%Task{due_date: date}, today), do: Date.compare(date, today) == :lt
end
