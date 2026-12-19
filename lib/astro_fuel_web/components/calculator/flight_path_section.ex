defmodule AstroFuelWeb.Calculator.FlightPathSection do
  @moduledoc false
  use AstroFuelWeb, :html

  alias AstroFuelWeb.Calculator.Format, as: MassFormat
  alias AstroFuelWeb.Calculator.Presenter

  attr :mission_issue, :map, default: nil
  attr :path_steps, :list, required: true
  attr :planet_options, :list, required: true
  attr :expanded_steps, :any, required: true

  def flight_path_section(assigns) do
    ~H"""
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
            <.flight_path_step
              :for={{step, index} <- Enum.with_index(@path_steps)}
              step={step}
              index={index}
              step_count={length(@path_steps)}
              planet_options={@planet_options}
              expanded_steps={@expanded_steps}
            />
          </ol>
        </.form>
      </div>
    </section>
    """
  end

  attr :step, :map, required: true
  attr :index, :integer, required: true
  attr :step_count, :integer, required: true
  attr :planet_options, :list, required: true
  attr :expanded_steps, :any, required: true

  defp flight_path_step(assigns) do
    ~H"""
    <li
      id={"step-#{@step.id}"}
      phx-mounted={JS.add_class("mission-fade-in")}
      class="relative pb-8 pl-14 last:pb-0"
    >
      <input type="hidden" name={"steps[#{@index}][id]"} value={@step.id} />
      <span
        class={[
          "absolute left-0 flex h-11 w-11 items-center justify-center rounded-full",
          @step.action == "launch" && "timeline-node-launch",
          @step.action == "land" && "timeline-node-land"
        ]}
      >
        <.icon
          name={if @step.action == "launch", do: "hero-arrow-up", else: "hero-arrow-down"}
          class="h-5 w-5"
        />
      </span>

      <div class="rounded-xl border border-slate-700/70 bg-slate-950/50 p-4 shadow-inner shadow-black/10 mission-fade-in">
        <div class="flex flex-wrap items-start justify-between gap-3">
          <div>
            <p class="text-xs font-medium uppercase tracking-wide text-slate-500">
              Step {@index + 1}
            </p>
            <p class="mt-0.5 text-base font-semibold text-white">
              {Presenter.action_label(@step.action)} — {Presenter.planet_label(@step.planet)}
            </p>
          </div>
          <div class="flex items-center gap-1">
            <button
              type="button"
              phx-click="move_step"
              phx-value-id={@step.id}
              phx-value-direction="up"
              disabled={@index == 0}
              aria-label="Move earlier"
              class="btn-ghost"
              title="Move earlier"
            >
              <.icon name="hero-chevron-up" class="h-4 w-4" />
            </button>
            <button
              type="button"
              phx-click="move_step"
              phx-value-id={@step.id}
              phx-value-direction="down"
              disabled={@index == @step_count - 1}
              aria-label="Move later"
              class="btn-ghost"
              title="Move later"
            >
              <.icon name="hero-chevron-down" class="h-4 w-4" />
            </button>
            <button
              type="button"
              phx-click="remove_step"
              phx-value-id={@step.id}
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
              name={"steps[#{@index}][action]"}
              id={"step-action-#{@step.id}"}
              label="Action"
              options={[{"Launch", "launch"}, {"Land", "land"}]}
              value={@step.action}
            />
          </div>
          <div class="mission-field">
            <.input
              type="select"
              name={"steps[#{@index}][planet]"}
              id={"step-planet-#{@step.id}"}
              label="Planet"
              options={@planet_options}
              value={@step.planet}
            />
          </div>
        </div>

        <dl class="mt-4 grid gap-3 sm:grid-cols-3">
          <div class="rounded-lg bg-slate-900/80 px-3 py-2">
            <dt class="text-xs text-slate-500">Gravity</dt>
            <dd class="text-sm font-semibold tabular-nums text-slate-200">
              {Presenter.gravity_text(@step.planet)} m/s²
            </dd>
          </div>
          <div class="rounded-lg bg-slate-900/80 px-3 py-2">
            <dt class="text-xs text-slate-500">Mass carried</dt>
            <dd
              id={"step-mass-#{@step.id}-#{@step.mass_in || "x"}"}
              phx-mounted={JS.add_class("mission-fade-in")}
              class="text-sm font-semibold tabular-nums text-slate-200"
            >
              {MassFormat.format_kg_display(@step.mass_in)}
            </dd>
          </div>
          <div class="rounded-lg border border-slate-700/60 bg-slate-900/50 px-3 py-2">
            <dt class="text-xs text-slate-500">Fuel this step</dt>
            <dd
              id={"step-fuel-#{@step.id}-#{@step.fuel || "x"}"}
              phx-mounted={JS.add_class("mission-fade-in")}
              class={[
                "text-sm font-semibold tabular-nums",
                @step.fuel && "text-fuel",
                !@step.fuel && "text-slate-500"
              ]}
            >
              {MassFormat.format_kg_display(@step.fuel)}
            </dd>
          </div>
        </dl>

        <.step_fuel_breakdown
          :if={@step.breakdown}
          step={@step}
          expanded?={MapSet.member?(@expanded_steps, @step.id)}
        />
      </div>
    </li>
    """
  end

  attr :step, :map, required: true
  attr :expanded?, :boolean, required: true

  defp step_fuel_breakdown(assigns) do
    ~H"""
    <div class="mt-4 border-t border-slate-700/60 pt-3">
      <button
        type="button"
        phx-click="toggle_breakdown"
        phx-value-id={@step.id}
        class="flex w-full items-center justify-between text-left text-sm font-medium text-sky-300 hover:text-sky-200"
      >
        <span>Fuel calculation details</span>
        <.icon
          name={if @expanded?, do: "hero-chevron-up", else: "hero-chevron-down"}
          class="h-4 w-4"
        />
      </button>
      <div
        :if={@expanded?}
        class="mt-3 space-y-3 rounded-lg bg-slate-900/90 p-3 text-xs text-slate-300 mission-fade-in"
      >
        <p>
          <span class="text-slate-500">Initial mass:</span>
          <span class="ml-2 font-semibold tabular-nums text-slate-100">
            {MassFormat.format_kg(@step.breakdown.mass)} kg
          </span>
        </p>
        <p>
          <span class="text-slate-500">Gravity:</span>
          <span class="ml-2 font-semibold tabular-nums text-slate-100">
            {@step.breakdown.gravity_label} m/s²
          </span>
        </p>
        <p class="text-slate-500">Fuel calculation</p>
        <p class="font-mono text-[11px] text-slate-400">
          mass × gravity × {@step.breakdown.coefficient} − {@step.breakdown.subtract}
        </p>
        <ul class="space-y-1.5">
          <li
            :for={{layer, layer_index} <- Enum.with_index(@step.breakdown.layers)}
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
          <span>{MassFormat.format_kg(@step.breakdown.total)} kg</span>
        </p>
      </div>
    </div>
    """
  end
end