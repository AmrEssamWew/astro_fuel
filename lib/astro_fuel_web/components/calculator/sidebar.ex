defmodule AstroFuelWeb.Calculator.Sidebar do
  @moduledoc false
  use AstroFuelWeb, :html

  alias AstroFuelWeb.Calculator.Format, as: MassFormat
  alias AstroFuelWeb.Calculator.Presenter

  attr :mission_status, :map, required: true
  attr :fuel_ready?, :boolean, required: true
  attr :total_fuel, :integer, default: nil
  attr :error_message, :string, default: nil
  attr :stats, :map, required: true

  def mission_sidebar(assigns) do
    ~H"""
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
            <p :if={@error_message && !Presenter.mass_error?(@error_message)} class="text-sm leading-6 text-rose-200">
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
            <p :if={!@fuel_ready? && Presenter.mass_error?(@error_message)} class="text-sm text-slate-500">—</p>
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
    """
  end
end