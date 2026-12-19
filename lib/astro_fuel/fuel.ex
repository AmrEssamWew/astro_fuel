defmodule AstroFuel.Fuel do
  @moduledoc """
  Fuel requirements for launch and landing maneuvers, including fuel needed to lift fuel.
  """

  alias AstroFuel.Planets

  @type action :: :launch | :land
  @type planet :: :earth | :moon | :mars
  @type step :: %{action: action(), planet: planet()}

  @spec step_fuel(non_neg_integer(), action(), atom()) :: non_neg_integer()
  def step_fuel(mass, action, planet) when is_integer(mass) and mass >= 0 do
    cond do
      mass <= 0 ->
        0

      not Planets.valid?(planet) ->
        0

      true ->
        gravity = Planets.gravity(planet)
        {coefficient, subtract} = coefficients(action)
        fuel_for_mass(mass, gravity, coefficient, subtract)
    end
  end

  @type leg :: %{
          action: action(),
          planet: planet(),
          fuel: non_neg_integer(),
          mass_in: non_neg_integer()
        }

  @spec mission_fuel(pos_integer() | String.t(), [step()]) ::
          {:ok, non_neg_integer()} | {:error, String.t()}
  def mission_fuel(equipment_mass, steps) when is_list(steps) do
    with {:ok, %{total: total}} <- mission_plan(equipment_mass, steps) do
      {:ok, total}
    end
  end

  @spec mission_plan(pos_integer() | String.t(), [step()]) ::
          {:ok, %{total: non_neg_integer(), legs: [leg()]}} | {:error, String.t()}
  def mission_plan(equipment_mass, steps) when is_list(steps) do
    with {:ok, mass} <- validate_equipment_mass(equipment_mass),
         {:ok, normalized} <- normalize_steps(steps) do
      {reversed_legs, _final_mass} =
        Enum.map_reduce(Enum.reverse(normalized), mass, fn step, current_mass ->
          fuel = step_fuel(current_mass, step.action, step.planet)

          leg = %{
            action: step.action,
            planet: step.planet,
            fuel: fuel,
            mass_in: current_mass
          }

          {leg, current_mass + fuel}
        end)

      legs = Enum.reverse(reversed_legs)
      total = Enum.reduce(legs, 0, fn leg, acc -> acc + leg.fuel end)
      {:ok, %{total: total, legs: legs}}
    end
  end

  @spec formula_parts(action()) :: %{coefficient: float(), subtract: non_neg_integer()}
  def formula_parts(:launch), do: %{coefficient: 0.042, subtract: 33}
  def formula_parts(:land), do: %{coefficient: 0.033, subtract: 42}

  @spec step_breakdown(non_neg_integer(), action(), atom()) :: [non_neg_integer()]
  def step_breakdown(mass, action, planet) do
    if mass <= 0 or not Planets.valid?(planet) do
      []
    else
      gravity = Planets.gravity(planet)
      {coefficient, subtract} = coefficients(action)
      collect_fuel_layers(mass, gravity, coefficient, subtract, [])
    end
  end

  defp validate_equipment_mass(mass) when is_integer(mass) and mass > 0, do: {:ok, mass}

  defp validate_equipment_mass(mass) when is_binary(mass) do
    case Integer.parse(String.trim(mass)) do
      {value, ""} when value > 0 -> {:ok, value}
      _ -> {:error, "Equipment mass must be a positive whole number (kg)"}
    end
  end

  defp validate_equipment_mass(_),
    do: {:error, "Equipment mass must be a positive whole number (kg)"}

  defp normalize_steps(steps) do
    normalized =
      Enum.map(steps, fn step ->
        action = normalize_action(step[:action] || step["action"])
        planet = normalize_planet(step[:planet] || step["planet"])

        cond do
          is_nil(action) -> {:error, "Each step needs a valid action (launch or land)"}
          is_nil(planet) -> {:error, "Each step needs a valid planet"}
          true -> {:ok, %{action: action, planet: planet}}
        end
      end)

    case Enum.find(normalized, &match?({:error, _}, &1)) do
      {:error, message} -> {:error, message}
      nil -> {:ok, Enum.map(normalized, fn {:ok, step} -> step end)}
    end
  end

  defp normalize_action(action) when action in [:launch, :land], do: action
  defp normalize_action("launch"), do: :launch
  defp normalize_action("land"), do: :land
  defp normalize_action(_), do: nil

  defp normalize_planet(planet) when is_atom(planet) do
    if Planets.valid?(planet), do: planet, else: nil
  end

  defp normalize_planet(planet) when is_binary(planet) do
    planet
    |> String.trim()
    |> String.downcase()
    |> String.to_existing_atom()
    |> then(fn atom -> if Planets.valid?(atom), do: atom, else: nil end)
  rescue
    ArgumentError -> nil
  end

  defp normalize_planet(_), do: nil

  defp coefficients(action) do
    %{coefficient: coefficient, subtract: subtract} = formula_parts(action)
    {coefficient, subtract}
  end

  defp fuel_for_mass(mass, gravity, coefficient, subtract) do
    case raw_fuel(mass, gravity, coefficient, subtract) do
      fuel when fuel <= 0 -> 0
      fuel -> fuel + fuel_for_mass(fuel, gravity, coefficient, subtract)
    end
  end

  defp collect_fuel_layers(mass, gravity, coefficient, subtract, acc) do
    case raw_fuel(mass, gravity, coefficient, subtract) do
      fuel when fuel <= 0 -> Enum.reverse(acc)
      fuel -> collect_fuel_layers(fuel, gravity, coefficient, subtract, [fuel | acc])
    end
  end

  defp raw_fuel(mass, gravity, coefficient, subtract) do
    (mass * gravity * coefficient - subtract) |> trunc()
  end
end