defmodule AstroFuelWeb.Calculator.ConfigSection do
  @moduledoc false
  use AstroFuelWeb, :html

  alias AstroFuelWeb.Calculator.Presenter

  attr :equipment_mass, :string, required: true
  attr :error_message, :string, default: nil
  attr :presets, :list, required: true
  attr :active_preset, :string, default: nil

  def config_section(assigns) do
    ~H"""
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
            <p :if={Presenter.mass_error?(@error_message)} class="mt-2 text-sm font-medium text-rose-400">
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
    """
  end
end