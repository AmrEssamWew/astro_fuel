defmodule AstroFuel.Planets do
  @moduledoc "Planets supported by the fuel calculator and their gravity."

  @gravity %{
    earth: 9.807,
    moon: 1.62,
    mars: 3.711
  }

  @names Map.keys(@gravity)

  def all, do: @names

  def gravity(planet) when planet in @names, do: Map.fetch!(@gravity, planet)

  def gravity(_), do: :error

  def valid?(planet), do: planet in @names

  def label(:earth), do: "Earth"
  def label(:moon), do: "Moon"
  def label(:mars), do: "Mars"

  def label(planet) when is_binary(planet) do
    planet
    |> String.trim()
    |> String.downcase()
    |> String.to_existing_atom()
    |> label()
  rescue
    ArgumentError -> planet
  end

  def select_options do
    Enum.map(@names, fn name -> {label(name), Atom.to_string(name)} end)
  end

  def gravity_label(planet) do
    case gravity(planet) do
      :error ->
        "—"

      value ->
        value
        |> :erlang.float_to_binary(decimals: 3)
        |> String.trim_trailing("0")
        |> String.trim_trailing(".")
    end
  end
end