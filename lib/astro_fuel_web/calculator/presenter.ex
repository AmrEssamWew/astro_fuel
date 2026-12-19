defmodule AstroFuelWeb.Calculator.Presenter do
  @moduledoc false

  alias AstroFuel.Fuel
  alias AstroFuel.MassInput
  alias AstroFuel.MissionSequence
  alias AstroFuel.Planets
  alias AstroFuelWeb.Calculator.Format, as: MassFormat

  def prepare_render(socket_assigns) do
    analysis = MissionSequence.analyze(socket_assigns.steps)
    stats = mission_stats(socket_assigns)

    path_steps =
      socket_assigns.steps
      |> decorate_steps(socket_assigns.legs)
      |> Enum.map(&enrich_step_breakdown/1)

    mission_status = status_display(analysis, socket_assigns, stats)
    fuel_ready? = mission_status.level == :valid && socket_assigns.total_fuel != nil

    %{
      path_steps: path_steps,
      stats: stats,
      mission_status: mission_status,
      fuel_ready?: fuel_ready?
    }
  end

  def mission_stats(assigns) do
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

  def mass_error?(message), do: is_binary(message) and String.contains?(message, "mass")

  def action_label("launch"), do: "Launch"
  def action_label("land"), do: "Land"
  def action_label(other), do: to_string(other)

  def planet_label(planet), do: Planets.label(planet)

  def gravity_text(planet) when is_binary(planet) do
    planet
    |> String.to_existing_atom()
    |> Planets.gravity_label()
  rescue
    ArgumentError -> "—"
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

  defp decorate_steps(steps, legs) do
    padding = List.duplicate(nil, max(length(steps) - length(legs), 0))

    Enum.zip_with(steps, legs ++ padding, fn step, leg ->
      Map.merge(step, %{
        fuel: leg && leg.fuel,
        mass_in: leg && leg.mass_in
      })
    end)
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
end