defmodule AstroFuelWeb.Calculator.Presets do
  @moduledoc false

  @apollo %{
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

  def all, do: [@apollo]
  def apollo, do: @apollo
end