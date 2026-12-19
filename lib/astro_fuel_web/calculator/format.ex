defmodule AstroFuelWeb.Calculator.Format do
  @moduledoc false

  @spec format_kg(integer()) :: String.t()
  def format_kg(number) when is_integer(number) do
    sign = if number < 0, do: "-", else: ""

    grouped =
      number
      |> abs()
      |> Integer.to_string()
      |> String.graphemes()
      |> Enum.reverse()
      |> Enum.chunk_every(3)
      |> Enum.map(&Enum.reverse/1)
      |> Enum.reverse()
      |> Enum.map_join(",", &Enum.join/1)

    sign <> grouped
  end

  @spec format_kg_display(integer() | nil) :: String.t()
  def format_kg_display(nil), do: "—"

  def format_kg_display(number) when is_integer(number) do
    "#{format_kg(number)} kg"
  end
end