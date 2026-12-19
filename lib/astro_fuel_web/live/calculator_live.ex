defmodule AstroFuelWeb.CalculatorLive do
  use AstroFuelWeb, :live_view

  alias AstroFuel.Fuel
  alias AstroFuel.MassInput
  alias AstroFuel.MissionSequence
  alias AstroFuel.Planets
  alias AstroFuelWeb.Calculator.Format, as: MassFormat

  @presets [
    %{
      id: "apollo",
      name: "Apollo 11",
      mass: "28801",
      summary: "Earth → Moon → Earth",
      description: "Historic lunar round trip with command module mass from the brief.",
      icon: "hero-moon",
      steps: [
        %{action: "launch", planet: "earth"},
        %{action: "land", planet: "moon"},
        %{action: "launch", planet: "moon"},
        %{action: "land", planet: "earth"}
      ]
    }
  ]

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
     |> assign(:presets, @presets)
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
        case Enum.find(@presets, &(&1.id == id)) do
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
    analysis = MissionSequence.analyze(assigns.steps)
    stats = mission_stats(assigns)
    mission_status = status_display(analysis, assigns, stats)

    path_steps =
      assigns.steps
      |> decorate_steps(assigns.legs)
      |> Enum.map(&enrich_step_breakdown/1)

    fuel_ready? = mission_status.level == :valid && assigns.total_fuel != nil

    assigns =
      assigns
      |> assign(:path_steps, path_steps)
      |> assign(:stats, stats)
      |> assign(:mission_status, mission_status)
      |> assign(:fuel_ready?, fuel_ready?)

    ~H"""
    <div class="mission-planner min-h-screen bg-gradient-to-b from-navy-950 via-navy-900 to-navy-950">
      <div class="pointer-events-none absolute inset-x-0 top-0 h-72 bg-[radial-gradient(ellipse_at_top,_rgba(56,189,248,0.12),_transparent_65%)]" />
      <div class="relative mx-auto max-w-6xl px-4 pb-28 pt-8 sm:px-6 lg:px-8 lg:pb-12">
        <header class="flex items-center gap-4 border-b border-slate-700/50 pb-8">
          <span class="flex h-12 w-12 items-center justify-center rounded-2xl bg-sky-500/15 text-sky-300 shadow-glow ring-1 ring-sky-400/30">
            <.icon name="hero-rocket-launch" class="h-6 w-6" />
          </span>
          <div>
            <p class="text-xs font-semibold uppercase tracking-[0.2em] text-sky-400/90">Mission planner</p>
            <h1 class="text-3xl font-semibold tracking-tight text-white">AstroFuel</h1>
          </div>
        </header>

        <div class="mt-8 grid items-start gap-6 md:grid-cols-[minmax(0,1fr)_19rem] lg:grid-cols-[minmax(0,1fr)_22rem] xl:grid-cols-[minmax(0,1fr)_24rem]">
          <div class="space-y-6">
            <section class="mission-card">
              <div class="mission-card-inner">
                <div class="flex flex-wrap items-start justify-between gap-4">
                  <div>
                    <h2 class="text-lg font-semibold text-white">Mission configuration</h2>
                    <p class="mt-1 text-sm text-slate-400">Set dry mass, then load an example or build your own path.</p>
                  </div>
                  <button type="button" phx-click="reset" class="btn-ghost !text-slate-300">
                    <.icon name="hero-arrow-path" class="h-4 w-4" /> Reset mission
                  </button>
                </div>

                <.form
                  for={%{}}
                  id="mission-form"
                  phx-change="update_mass"
                  phx-submit="ignore_submit"
                  class="mt-6"
                >
                  <div class="mission-field">
                    <label for="equipment_mass" class="mission-label">Spacecraft mass (kg)</label>
                    <p class="mt-1 text-sm text-slate-500">Equipment only — fuel is calculated and added by each step.</p>
                    <input
                      type="text"
                      inputmode="numeric"
                      pattern="[0-9]*"
                      name="equipment_mass"
                      id="equipment_mass"
                      value={@equipment_mass}
                      autocomplete="off"
                      placeholder="Enter mass in kg"
                      phx-debounce="300"
                      class="mission-mass-input"
                    />
                    <p :if={mass_error?(@error_message)} class="mt-2 text-sm font-medium text-rose-400">
                      {@error_message}
                    </p>
                  </div>
                </.form>

                <div class="mt-8">
                  <h3 class="text-sm font-semibold text-slate-200">Example mission</h3>
                  <%= for preset <- @presets do %>
                    <button
                      type="button"
                      id={"preset-#{preset.id}"}
                      phx-click="toggle_preset"
                      phx-value-id={preset.id}
                      aria-pressed={@active_preset == preset.id}
                      class={[
                        "mt-3 flex w-full items-center justify-between gap-3 rounded-xl border px-4 py-3 text-left",
                        @active_preset == preset.id &&
                          "border-sky-400/50 bg-sky-500/10",
                        @active_preset != preset.id &&
                          "border-slate-700/80 bg-slate-950/40 hover:border-slate-500 hover:bg-slate-900/60"
                      ]}
                    >
                      <span class="flex items-center gap-3">
                        <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-slate-800 text-slate-300">
                          <.icon name={preset.icon} class="h-5 w-5" />
                        </span>
                        <span class="text-sm font-semibold text-white">Load {preset.name}</span>
                      </span>
                      <span :if={@active_preset == preset.id} class="text-xs font-medium text-sky-300">
                        Active
                      </span>
                    </button>
                    <div
                      :if={@active_preset == preset.id}
                      class="mt-2 rounded-xl border border-sky-500/20 bg-sky-500/5 px-4 py-3 text-sm text-slate-300"
                    >
                      <p class="font-medium text-white">{preset.name}</p>
                      <p class="mt-1 text-sky-300/90">{preset.summary}</p>
                      <p class="mt-2 text-xs leading-relaxed text-slate-400">{preset.description}</p>
                    </div>
                  <% end %>
                </div>
              </div>
            </section>

            <section class="mission-card">
              <div class="mission-card-inner">
                <div class="flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <h2 class="text-lg font-semibold text-white">Flight path</h2>
                    <p class="mt-1 text-sm text-slate-400">
                      A connected timeline — launch and land in the order the ship actually flies.
                    </p>
                  </div>
                  <button type="button" id="add-step" phx-click="add_step" class="btn-primary">
                    <.icon name="hero-plus" class="h-4 w-4" /> Add step
                  </button>
                </div>

                <div
                  :if={@mission_issue && @mission_issue.status == :invalid}
                  class="mt-4 rounded-xl border border-rose-500/35 bg-rose-950/35 px-4 py-4"
                >
                  <p class="text-sm font-semibold text-rose-100">{@mission_issue.title}</p>
                  <p class="mt-2 text-sm text-rose-200/90">{@mission_issue.message}</p>
                  <p class="mt-3 text-sm text-rose-100/80">{@mission_issue.hint}</p>
                </div>

                <div
                  :if={@mission_issue && @mission_issue.status == :incomplete}
                  class="mt-4 rounded-xl border border-amber-500/30 bg-amber-950/20 px-4 py-4"
                >
                  <p class="text-sm font-semibold text-amber-100">{@mission_issue.title}</p>
                  <p class="mt-2 text-sm text-amber-200/90">{@mission_issue.message}</p>
                  <p class="mt-3 text-sm text-amber-100/80">{@mission_issue.hint}</p>
                </div>

                <.form
                  for={%{}}
                  id="steps-form"
                  phx-change="update_steps"
                  phx-submit="ignore_submit"
                  class="relative mt-8 min-h-[6rem]"
                >
                  <div :if={@path_steps != []} class="timeline-rail" aria-hidden="true" />
                  <ol class="relative space-y-0">
                    <li :if={@path_steps == []} class="rounded-xl border border-dashed border-slate-600/50 bg-slate-950/25 px-6 py-12 text-center">
                      <p class="text-3xl" aria-hidden="true">🚀</p>
                      <p class="mt-4 text-base font-semibold text-slate-200">No flight path yet</p>
                      <p class="mx-auto mt-2 max-w-xs text-sm text-slate-400">
                        Start planning your interplanetary mission.
                      </p>
                      <button type="button" phx-click="add_step" class="btn-primary mt-6">
                        <.icon name="hero-plus" class="h-4 w-4" /> Add first step
                      </button>
                    </li>
                    <li
                      :for={{step, index} <- Enum.with_index(@path_steps)}
                      id={"step-#{step.id}"}
                      phx-mounted={JS.add_class("mission-fade-in")}
                      class="relative pb-8 pl-14 last:pb-0"
                    >
                      <input type="hidden" name={"steps[#{index}][id]"} value={step.id} />
                      <span
                        class={[
                          "absolute left-0 flex h-11 w-11 items-center justify-center rounded-full",
                          step.action == "launch" && "timeline-node-launch",
                          step.action == "land" && "timeline-node-land"
                        ]}
                      >
                        <.icon
                          name={if step.action == "launch", do: "hero-arrow-up", else: "hero-arrow-down"}
                          class="h-5 w-5"
                        />
                      </span>

                      <div class="rounded-xl border border-slate-700/70 bg-slate-950/50 p-4 shadow-inner shadow-black/10 mission-fade-in">
                        <div class="flex flex-wrap items-start justify-between gap-3">
                          <div>
                            <p class="text-xs font-medium uppercase tracking-wide text-slate-500">
                              Step {index + 1}
                            </p>
                            <p class="mt-0.5 text-base font-semibold text-white">
                              {action_label(step.action)} — {planet_label(step.planet)}
                            </p>
                          </div>
                          <div class="flex items-center gap-1">
                            <button
                              type="button"
                              phx-click="move_step"
                              phx-value-id={step.id}
                              phx-value-direction="up"
                              disabled={index == 0}
                              aria-label="Move earlier"
                              class="btn-ghost"
                              title="Move earlier"
                            >
                              <.icon name="hero-chevron-up" class="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              phx-click="move_step"
                              phx-value-id={step.id}
                              phx-value-direction="down"
                              disabled={index == length(@path_steps) - 1}
                              aria-label="Move later"
                              class="btn-ghost"
                              title="Move later"
                            >
                              <.icon name="hero-chevron-down" class="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              phx-click="remove_step"
                              phx-value-id={step.id}
                              class="btn-danger-ghost"
                              aria-label="Remove step"
                            >
                              <.icon name="hero-trash" class="h-4 w-4" />
                            </button>
                          </div>
                        </div>

                        <div class="mt-4 grid gap-3 sm:grid-cols-2">
                          <div class="mission-field">
                            <.input
                              type="select"
                              name={"steps[#{index}][action]"}
                              id={"step-action-#{step.id}"}
                              label="Action"
                              options={[{"Launch", "launch"}, {"Land", "land"}]}
                              value={step.action}
                            />
                          </div>
                          <div class="mission-field">
                            <.input
                              type="select"
                              name={"steps[#{index}][planet]"}
                              id={"step-planet-#{step.id}"}
                              label="Planet"
                              options={@planet_options}
                              value={step.planet}
                            />
                          </div>
                        </div>

                        <dl class="mt-4 grid gap-3 sm:grid-cols-3">
                          <div class="rounded-lg bg-slate-900/80 px-3 py-2">
                            <dt class="text-xs text-slate-500">Gravity</dt>
                            <dd class="text-sm font-semibold tabular-nums text-slate-200">
                              {gravity_text(step.planet)} m/s²
                            </dd>
                          </div>
                          <div class="rounded-lg bg-slate-900/80 px-3 py-2">
                            <dt class="text-xs text-slate-500">Mass carried</dt>
                            <dd
                              id={"step-mass-#{step.id}-#{step.mass_in || "x"}"}
                              phx-mounted={JS.add_class("mission-fade-in")}
                              class="text-sm font-semibold tabular-nums text-slate-200"
                            >
                              {MassFormat.format_kg_display(step.mass_in)}
                            </dd>
                          </div>
                          <div class="rounded-lg border border-slate-700/60 bg-slate-900/50 px-3 py-2">
                            <dt class="text-xs text-slate-500">Fuel this step</dt>
                            <dd
                              id={"step-fuel-#{step.id}-#{step.fuel || "x"}"}
                              phx-mounted={JS.add_class("mission-fade-in")}
                              class={[
                                "text-sm font-semibold tabular-nums",
                                step.fuel && "text-fuel",
                                !step.fuel && "text-slate-500"
                              ]}
                            >
                              {MassFormat.format_kg_display(step.fuel)}
                            </dd>
                          </div>
                        </dl>

                        <div :if={step.breakdown} class="mt-4 border-t border-slate-700/60 pt-3">
                          <button
                            type="button"
                            phx-click="toggle_breakdown"
                            phx-value-id={step.id}
                            class="flex w-full items-center justify-between text-left text-sm font-medium text-sky-300 hover:text-sky-200"
                          >
                            <span>Fuel calculation details</span>
                            <.icon
                              name={
                                if MapSet.member?(@expanded_steps, step.id),
                                  do: "hero-chevron-up",
                                  else: "hero-chevron-down"
                              }
                              class="h-4 w-4"
                            />
                          </button>
                          <div
                            :if={MapSet.member?(@expanded_steps, step.id)}
                            class="mt-3 space-y-3 rounded-lg bg-slate-900/90 p-3 text-xs text-slate-300 mission-fade-in"
                          >
                            <p>
                              <span class="text-slate-500">Initial mass:</span>
                              <span class="ml-2 font-semibold tabular-nums text-slate-100">
                                {MassFormat.format_kg(step.breakdown.mass)} kg
                              </span>
                            </p>
                            <p>
                              <span class="text-slate-500">Gravity:</span>
                              <span class="ml-2 font-semibold tabular-nums text-slate-100">
                                {step.breakdown.gravity_label} m/s²
                              </span>
                            </p>
                            <p class="text-slate-500">Fuel calculation</p>
                            <p class="font-mono text-[11px] text-slate-400">
                              mass × gravity × {step.breakdown.coefficient} − {step.breakdown.subtract}
                            </p>
                            <ul class="space-y-1.5">
                              <li
                                :for={{layer, layer_index} <- Enum.with_index(step.breakdown.layers)}
                                class="flex justify-between gap-2 tabular-nums"
                              >
                                <span>
                                  {if layer_index == 0, do: "Initial fuel", else: "Additional fuel"}
                                </span>
                                <span class="font-medium text-slate-100">{MassFormat.format_kg(layer)} kg</span>
                              </li>
                            </ul>
                            <p class="flex justify-between border-t border-slate-700/80 pt-2 font-semibold text-fuel tabular-nums">
                              <span>Total step fuel</span>
                              <span>{MassFormat.format_kg(step.breakdown.total)} kg</span>
                            </p>
                          </div>
                        </div>
                      </div>
                    </li>
                  </ol>
                </.form>
              </div>
            </section>
          </div>

          <aside class="space-y-5 md:sticky md:top-6">
            <section class="mission-card">
              <div class="mission-card-inner">
                <p class="mission-label">Mission status</p>
                <div class="mt-3 flex items-start gap-3">
                  <span class={["mt-1 h-2.5 w-2.5 shrink-0 rounded-full", @mission_status.dot]} />
                  <div class="min-w-0">
                    <p class="text-sm font-semibold text-white">{@mission_status.label}</p>
                    <p class="mt-1 text-sm text-slate-300">{@mission_status.headline}</p>
                    <p class="mt-1 text-xs text-slate-500">{@mission_status.sub}</p>
                  </div>
                </div>
              </div>
            </section>

            <section
              id="fuel-result"
              class={[
                "overflow-hidden rounded-2xl border shadow-xl",
                !@fuel_ready? && "border-slate-700/50 bg-slate-950/50 opacity-90",
                @fuel_ready? &&
                  "border-slate-700/60 bg-gradient-to-br from-slate-900 to-navy-900 shadow-black/30"
              ]}
            >
              <div class="border-b border-slate-700/50 px-5 py-4">
                <p class="text-xs font-semibold uppercase tracking-[0.18em] text-slate-400">Total fuel required</p>
              </div>
              <div class="px-5 py-5">
                <div class="mission-fuel-total flex min-h-[4.5rem] items-center">
                  <p :if={@error_message && !mass_error?(@error_message)} class="text-sm leading-6 text-rose-200">
                    {@error_message}
                  </p>
                  <p
                    :if={@fuel_ready?}
                    id={"total-fuel-#{@total_fuel}"}
                    phx-mounted={JS.add_class("mission-fade-in")}
                    class="text-4xl font-semibold tracking-tight text-fuel tabular-nums lg:text-5xl"
                  >
                    {MassFormat.format_kg(@total_fuel)}
                    <span class="text-lg font-medium text-fuel-muted">kg</span>
                  </p>
                  <p :if={!@fuel_ready? && !@error_message} class="text-sm text-slate-500">—</p>
                  <p :if={!@fuel_ready? && mass_error?(@error_message)} class="text-sm text-slate-500">—</p>
                </div>
              </div>
            </section>

            <section class="mission-card">
              <div class="mission-card-inner">
                <h2 class="text-sm font-semibold text-white">Mission summary</h2>
                <table class="summary-table mt-4 w-full">
                  <tbody>
                    <tr class="border-b border-slate-800/80">
                      <th scope="row">Spacecraft mass</th>
                      <td class="text-right">{@stats.mass_label}</td>
                    </tr>
                    <tr class="border-b border-slate-800/80">
                      <th scope="row">Flight steps</th>
                      <td class="text-right">{@stats.step_count}</td>
                    </tr>
                    <tr class="border-b border-slate-800/80">
                      <th scope="row">Total fuel</th>
                      <td
                        id={"summary-fuel-#{@stats.total_fuel_label}"}
                        phx-mounted={JS.add_class("mission-fade-in")}
                        class="text-right text-fuel"
                      >
                        {@stats.total_fuel_label}
                      </td>
                    </tr>
                    <tr class="border-b border-slate-800/80">
                      <th scope="row">Total launch operations</th>
                      <td class="text-right">{@stats.launch_count}</td>
                    </tr>
                    <tr>
                      <th scope="row">Total landing operations</th>
                      <td class="text-right">{@stats.land_count}</td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </section>

          </aside>
        </div>
      </div>

      <div class="fixed inset-x-0 bottom-0 z-40 border-t border-slate-700/80 bg-navy-900/95 px-4 py-3 backdrop-blur md:hidden">
        <div class="mx-auto flex max-w-6xl items-center justify-between gap-4">
          <div>
            <p class="text-[10px] font-semibold uppercase tracking-wider text-slate-500">Total fuel</p>
            <p :if={!@fuel_ready?} class="text-sm text-slate-400">—</p>
            <p
              :if={@fuel_ready?}
              class="text-xl font-semibold tabular-nums text-fuel mission-fade-in"
            >
              {MassFormat.format_kg(@total_fuel)} kg
            </p>
          </div>
          <button type="button" phx-click="add_step" class="btn-primary shrink-0">
            <.icon name="hero-plus" class="h-4 w-4" />
          </button>
        </div>
      </div>
    </div>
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

  defp decorate_steps(steps, legs) do
    padding = List.duplicate(nil, max(length(steps) - length(legs), 0))

    Enum.zip_with(steps, legs ++ padding, fn step, leg ->
      Map.merge(step, %{
        fuel: leg && leg.fuel,
        mass_in: leg && leg.mass_in
      })
    end)
  end

  defp mission_stats(assigns) do
    mass = MassInput.parse(assigns.equipment_mass)
    steps = assigns.steps

    %{
      mass: mass,
      mass_label: if(mass, do: "#{MassFormat.format_kg(mass)} kg", else: "—"),
      step_count: length(steps),
      launch_count: Enum.count(steps, &(&1.action == "launch")),
      land_count: Enum.count(steps, &(&1.action == "land")),
      total_fuel: assigns.total_fuel,
      total_fuel_label:
        if(assigns.total_fuel, do: "#{MassFormat.format_kg(assigns.total_fuel)} kg", else: "—")
    }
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

  defp status_display(:empty, _assigns, _stats) do
    %{
      level: :incomplete,
      dot: "bg-amber-400 shadow-[0_0_8px_rgba(251,191,36,0.55)]",
      label: "Incomplete mission",
      headline: "No flight path yet",
      sub: "Add steps to plan your route."
    }
  end

  defp status_display(:valid, assigns, stats) do
    cond do
      assigns.total_fuel != nil ->
        %{
          level: :valid,
          dot: "bg-emerald-400 shadow-[0_0_8px_rgba(52,211,153,0.55)]",
          label: "Valid mission",
          headline: "Valid flight path",
          sub:
            "#{stats.step_count} operations · #{stats.launch_count} launches · #{stats.land_count} landings"
        }

      MassInput.parse(assigns.equipment_mass) == nil ->
        %{
          level: :incomplete,
          dot: "bg-amber-400 shadow-[0_0_8px_rgba(251,191,36,0.55)]",
          label: "Incomplete mission",
          headline: "Flight path looks good",
          sub: "Enter spacecraft mass to calculate fuel."
        }

      true ->
        %{
          level: :incomplete,
          dot: "bg-amber-400 shadow-[0_0_8px_rgba(251,191,36,0.55)]",
          label: "Incomplete mission",
          headline: "Valid flight path",
          sub: "Complete configuration to see fuel."
        }
    end
  end

  defp status_display(%{status: :incomplete} = issue, _assigns, stats) do
    %{
      level: :incomplete,
      dot: "bg-amber-400 shadow-[0_0_8px_rgba(251,191,36,0.55)]",
      label: "Incomplete mission",
      headline: issue.message,
      sub:
        if(stats.step_count > 0,
          do: "#{stats.step_count} operations · #{stats.launch_count} launches · #{stats.land_count} landings",
          else: issue.hint
        )
    }
  end

  defp status_display(%{status: :invalid}, _assigns, _stats) do
    %{
      level: :invalid,
      dot: "bg-rose-400 shadow-[0_0_8px_rgba(251,113,133,0.55)]",
      label: "Invalid mission",
      headline: "Fix the flight path",
      sub: "See details under Flight path."
    }
  end

  defp enrich_step_breakdown(step) do
    Map.put(step, :breakdown, breakdown_for_step(step))
  end

  defp breakdown_for_step(%{mass_in: mass, action: action, planet: planet, fuel: fuel})
       when is_integer(mass) and mass > 0 and is_integer(fuel) do
    with {:ok, action_atom} <- action_atom(action),
         {:ok, planet_atom} <- planet_atom(planet) do
      parts = Fuel.formula_parts(action_atom)
      gravity = Planets.gravity(planet_atom)
      layers = Fuel.step_breakdown(mass, action_atom, planet_atom)

      %{
        mass: mass,
        gravity: gravity,
        gravity_label: Planets.gravity_label(planet_atom),
        coefficient: parts.coefficient,
        subtract: parts.subtract,
        layers: layers,
        total: fuel
      }
    else
      _ -> nil
    end
  end

  defp breakdown_for_step(_), do: nil

  defp action_atom("launch"), do: {:ok, :launch}
  defp action_atom("land"), do: {:ok, :land}
  defp action_atom(_), do: :error

  defp planet_atom(planet) when is_binary(planet) do
    {:ok, String.to_existing_atom(planet)}
  rescue
    ArgumentError -> :error
  end

  defp mass_error?(message), do: is_binary(message) and String.contains?(message, "mass")

  defp action_label("launch"), do: "Launch"
  defp action_label("land"), do: "Land"
  defp action_label(other), do: to_string(other)

  defp planet_label(planet), do: Planets.label(planet)

  defp gravity_text(planet) when is_binary(planet) do
    planet
    |> String.to_existing_atom()
    |> Planets.gravity_label()
  rescue
    ArgumentError -> "—"
  end
end