defmodule AstroFuel.MissionSequence do
  @moduledoc "Flight-path sequence validation."

  alias AstroFuel.Planets

  @type step :: %{optional(:action) => String.t(), optional(:planet) => String.t()}

  @type status :: :empty | :valid | :incomplete | :invalid

  @type issue :: %{
          status: status(),
          title: String.t() | nil,
          message: String.t() | nil,
          hint: String.t() | nil
        }

  @spec validate([step()]) :: :ok | {:error, String.t()}
  def validate(steps) do
    case analyze(steps) do
      :empty -> :ok
      :valid -> :ok
      %{status: :incomplete, message: message} -> {:error, message}
      %{status: :invalid, message: message} -> {:error, message}
    end
  end

  @spec analyze([step()]) :: :empty | :valid | issue()
  def analyze([]), do: :empty

  def analyze(steps) when is_list(steps) do
    with :ok <- validate_transitions(steps),
         :ok <- validate_ends_with_land(steps) do
      :valid
    else
      {:error, message} ->
        if incomplete_message?(message) do
          %{
            status: :incomplete,
            title: "Incomplete mission",
            message: message,
            hint: hint_for_incomplete(message)
          }
        else
          %{
            status: :invalid,
            title: "Invalid flight path",
            message: message,
            hint: hint_for_invalid(message)
          }
        end
    end
  end

  @spec default_next_step([step()]) :: %{action: String.t(), planet: String.t()}
  def default_next_step([]) do
    %{action: "launch", planet: "earth"}
  end

  def default_next_step(steps) do
    case List.last(steps) do
      %{action: "launch", planet: launch_planet} ->
        %{action: "land", planet: default_land_planet(launch_planet)}

      %{action: "land", planet: land_planet} ->
        %{action: "launch", planet: land_planet}

      _ ->
        %{action: "launch", planet: "earth"}
    end
  end

  defp incomplete_message?(message) do
    String.contains?(message, "end with a landing")
  end

  defp hint_for_incomplete(_message) do
    "Add a landing step after your last launch to complete the mission."
  end

  defp hint_for_invalid(message) do
    cond do
      String.contains?(message, "start with a launch") ->
        "Change the first step to Launch to continue."

      String.contains?(message, "alternate") ->
        "Reorder or edit steps so launch and land alternate."

      String.contains?(message, "same planet") ->
        "Pick a different planet for the landing."

      String.contains?(message, "must launch from") ->
        "Set the launch planet to match where you landed on the previous step."

      true ->
        "Fix the highlighted sequence issue in your flight path."
    end
  end

  defp validate_transitions(steps) do
    steps
    |> Enum.with_index()
    |> Enum.reduce_while(:ok, fn {step, index}, :ok ->
      case validate_step_at(steps, step, index) do
        :ok -> {:cont, :ok}
        {:error, _} = err -> {:halt, err}
      end
    end)
  end

  defp validate_step_at(steps, step, index) do
    action = Map.get(step, :action) || Map.get(step, "action")
    planet = Map.get(step, :planet) || Map.get(step, "planet")
    prev = if index > 0, do: Enum.at(steps, index - 1), else: nil

    cond do
      index == 0 and action != "launch" ->
        {:error, "Your mission must start with a launch operation."}

      index > 0 and action == prev_action(prev) ->
        {:error, "Steps must alternate launch and land — no two #{action}s in a row (step #{index + 1})."}

      index > 0 and action == "land" and prev_action(prev) == "launch" and planet == prev_planet(prev) ->
        {:error,
         "Cannot land on #{Planets.label(planet)} after launching from the same planet (step #{index + 1})."}

      index > 0 and action == "launch" and prev_action(prev) == "land" and planet != prev_planet(prev) ->
        {:error,
         "After landing on #{Planets.label(prev_planet(prev))}, step #{index + 1} must launch from that planet."}

      true ->
        :ok
    end
  end

  defp validate_ends_with_land(steps) do
    case List.last(steps) do
      %{action: "launch"} ->
        {:error, "A complete mission must end with a landing."}

      %{"action" => "launch"} ->
        {:error, "A complete mission must end with a landing."}

      _ ->
        :ok
    end
  end

  defp prev_action(%{action: action}), do: action
  defp prev_action(%{"action" => action}), do: action
  defp prev_action(_), do: nil

  defp prev_planet(%{planet: planet}), do: planet
  defp prev_planet(%{"planet" => planet}), do: planet
  defp prev_planet(_), do: nil

  defp default_land_planet(launch_planet) do
    Planets.all()
    |> Enum.map(&Atom.to_string/1)
    |> Enum.find(&(&1 != launch_planet))
    |> Kernel.||("moon")
  end
end