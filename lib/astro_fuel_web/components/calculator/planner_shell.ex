defmodule AstroFuelWeb.Calculator.PlannerShell do
  @moduledoc false
  use AstroFuelWeb, :html

  alias AstroFuelWeb.Calculator.Format, as: MassFormat

  attr :fuel_ready?, :boolean, required: true
  attr :total_fuel, :integer, default: nil
  slot :inner_block, required: true

  def planner_page(assigns) do
    ~H"""
    <div class="mission-planner min-h-screen bg-gradient-to-b from-navy-950 via-navy-900 to-navy-950">
      <div class="pointer-events-none absolute inset-x-0 top-0 h-72 bg-[radial-gradient(ellipse_at_top,_rgba(56,189,248,0.12),_transparent_65%)]" />
      <div class="relative mx-auto max-w-6xl px-4 pb-28 pt-8 sm:px-6 lg:px-8 lg:pb-12">
        <.planner_header />
        {render_slot(@inner_block)}
      </div>
      <.mobile_fuel_bar fuel_ready?={@fuel_ready?} total_fuel={@total_fuel} />
    </div>
    """
  end

  def planner_header(assigns) do
    ~H"""
    <header class="flex items-center gap-4 border-b border-slate-700/50 pb-8">
      <span class="flex h-12 w-12 items-center justify-center rounded-2xl bg-sky-500/15 text-sky-300 shadow-glow ring-1 ring-sky-400/30">
        <.icon name="hero-rocket-launch" class="h-6 w-6" />
      </span>
      <div>
        <p class="text-xs font-semibold uppercase tracking-[0.2em] text-sky-400/90">Mission planner</p>
        <h1 class="text-3xl font-semibold tracking-tight text-white">AstroFuel</h1>
      </div>
    </header>
    """
  end

  attr :fuel_ready?, :boolean, required: true
  attr :total_fuel, :integer, default: nil

  def mobile_fuel_bar(assigns) do
    ~H"""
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
    """
  end
end