defmodule AstroFuelWeb.CalculatorLive do
  use AstroFuelWeb, :live_view

  import AstroFuelWeb.Calculator.ConfigSection
  import AstroFuelWeb.Calculator.FlightPathSection
  import AstroFuelWeb.Calculator.PlannerShell
  import AstroFuelWeb.Calculator.Sidebar

  alias AstroFuel.Fuel
  alias AstroFuel.MissionSequence
  alias AstroFuel.Planets
  alias AstroFuelWeb.Calculator.Presets
  alias AstroFuelWeb.Calculator.Presenter

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Mission fuel calculator")
     |> assign(:equipment_mass, "")
     |> assign(:steps, [])
     |> assign(:legs, [])
     |> assign(:total_fuel, nil)
     |> assign(:error_message, nil)
     |> assign(:mission_issue, nil)
     |> assign(:expanded_steps, MapSet.new())
     |> assign(:active_preset, nil)
     |> assign(:next_step_id, 1)
     |> assign(:presets, Presets.all())
     |> assign_planet_options()}
  end

  @impl true
  def handle_event("update_mass", %{"equipment_mass" => mass}, socket) do
    socket =
      socket
      |> assign(:equipment_mass, mass)
      |> assign(:active_preset, nil)
      |> recalculate()

    {:noreply, socket}
  end

  def handle_event("ignore_submit", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_event("add_step", _params, socket) do
    next = MissionSequence.default_next_step(socket.assigns.steps)
    step = Map.put(next, :id, socket.assigns.next_step_id)

    socket =
      socket
      |> update(:next_step_id, &(&1 + 1))
      |> update(:steps, fn steps -> steps ++ [step] end)
      |> assign(:active_preset, nil)
      |> recalculate()

    {:noreply, socket}
  end

  @impl true
  def handle_event("remove_step", %{"id" => id}, socket) do
    id = String.to_integer(id)

    socket =
      socket
      |> update(:steps, fn steps -> Enum.reject(steps, &(&1.id == id)) end)
      |> assign(:active_preset, nil)
      |> recalculate()

    {:noreply, socket}
  end

  @impl true
  def handle_event("move_step", %{"id" => id, "direction" => direction}, socket) do
    id = String.to_integer(id)
    steps = socket.assigns.steps
    index = Enum.find_index(steps, &(&1.id == id))
    target = if direction == "up", do: index - 1, else: index + 1

    socket =
      if is_integer(index) and target >= 0 and target < length(steps) do
        socket
        |> assign(:steps, swap_steps(steps, index, target))
        |> assign(:active_preset, nil)
        |> recalculate()
      else
        socket
      end

    {:noreply, socket}
  end

  @impl true
  def handle_event("update_steps", %{"steps" => steps_params}, socket) do
    steps =
      steps_params
      |> Enum.sort_by(fn {index, _} -> String.to_integer(index) end)
      |> Enum.map(fn {_index, step} ->
        %{
          id: String.to_integer(step["id"]),
          action: step["action"],
          planet: step["planet"]
        }
      end)

    socket =
      socket
      |> assign(:steps, steps)
      |> assign(:active_preset, nil)
      |> recalculate()

    {:noreply, socket}
  end

  @impl true
  def handle_event("toggle_preset", %{"id" => id}, socket) do
    socket =
      if socket.assigns.active_preset == id do
        socket
        |> assign(:equipment_mass, "")
        |> assign(:steps, [])
        |> assign(:active_preset, nil)
        |> assign(:next_step_id, 1)
        |> assign(:expanded_steps, MapSet.new())
        |> recalculate()
      else
        case Enum.find(Presets.all(), &(&1.id == id)) do
          nil ->
            socket

          preset ->
            {steps, next_id} = steps_from_preset(preset.steps)

            socket
            |> assign(:equipment_mass, preset.mass)
            |> assign(:steps, steps)
            |> assign(:next_step_id, next_id)
            |> assign(:active_preset, preset.id)
            |> assign(:expanded_steps, MapSet.new())
            |> recalculate()
        end
      end

    {:noreply, socket}
  end

  @impl true
  def handle_event("reset", _params, socket) do
    socket =
      socket
      |> assign(:equipment_mass, "")
      |> assign(:steps, [])
      |> assign(:active_preset, nil)
      |> assign(:next_step_id, 1)
      |> assign(:expanded_steps, MapSet.new())
      |> recalculate()

    {:noreply, socket}
  end

  @impl true
  def handle_event("toggle_breakdown", %{"id" => id}, socket) do
    id = String.to_integer(id)
    expanded = socket.assigns.expanded_steps

    expanded =
      if MapSet.member?(expanded, id) do
        MapSet.delete(expanded, id)
      else
        MapSet.put(expanded, id)
      end

    {:noreply, assign(socket, expanded_steps: expanded)}
  end

  @impl true
  def render(assigns) do
    rendered = Presenter.prepare_render(assigns)

    assigns =
      assigns
      |> assign(:path_steps, rendered.path_steps)
      |> assign(:stats, rendered.stats)
      |> assign(:mission_status, rendered.mission_status)
      |> assign(:fuel_ready?, rendered.fuel_ready?)

    ~H"""
    <.planner_page fuel_ready?={@fuel_ready?} total_fuel={@total_fuel}>
      <div class="mt-8 grid items-start gap-6 md:grid-cols-[minmax(0,1fr)_19rem] lg:grid-cols-[minmax(0,1fr)_22rem] xl:grid-cols-[minmax(0,1fr)_24rem]">
        <div class="space-y-6">
          <.config_section
            equipment_mass={@equipment_mass}
            error_message={@error_message}
            presets={@presets}
            active_preset={@active_preset}
          />
          <.flight_path_section
            mission_issue={@mission_issue}
            path_steps={@path_steps}
            planet_options={@planet_options}
            expanded_steps={@expanded_steps}
          />
        </div>

        <.mission_sidebar
          mission_status={@mission_status}
          fuel_ready?={@fuel_ready?}
          total_fuel={@total_fuel}
          error_message={@error_message}
          stats={@stats}
        />
      </div>
    </.planner_page>
    """
  end

  defp steps_from_preset(steps) do
    numbered =
      steps
      |> Enum.with_index(1)
      |> Enum.map(fn {step, id} -> Map.put(step, :id, id) end)

    {numbered, length(numbered) + 1}
  end

  defp swap_steps(steps, index, target) do
    a = Enum.at(steps, index)
    b = Enum.at(steps, target)

    steps
    |> List.replace_at(index, b)
    |> List.replace_at(target, a)
  end

  defp assign_planet_options(socket) do
    assign(socket, :planet_options, Planets.select_options())
  end

  defp recalculate(socket) do
    mass = socket.assigns.equipment_mass
    steps = socket.assigns.steps
    analysis = MissionSequence.analyze(steps)

    mission_issue =
      case analysis do
        issue when is_map(issue) -> issue
        _ -> nil
      end

    cond do
      steps == [] ->
        assign(socket, mission_issue: nil, total_fuel: nil, error_message: nil, legs: [])

      match?(%{status: :invalid}, analysis) ->
        assign(socket, mission_issue: mission_issue, total_fuel: nil, error_message: nil, legs: [])

      match?(%{status: :incomplete}, analysis) ->
        assign(socket, mission_issue: mission_issue, total_fuel: nil, error_message: nil, legs: [])

      mass == "" ->
        assign(socket, mission_issue: nil, total_fuel: nil, error_message: nil, legs: [])

      true ->
        case Fuel.mission_plan(mass, steps) do
          {:ok, %{total: total, legs: legs}} ->
            assign(socket, mission_issue: nil, total_fuel: total, error_message: nil, legs: legs)

          {:error, message} ->
            assign(socket, mission_issue: nil, total_fuel: nil, error_message: message, legs: [])
        end
    end
  end
end