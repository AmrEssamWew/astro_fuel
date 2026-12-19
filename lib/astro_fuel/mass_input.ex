defmodule AstroFuel.MassInput do
  @moduledoc false

  @spec parse(String.t()) :: pos_integer() | nil
  def parse(""), do: nil

  def parse(mass) when is_binary(mass) do
    case Integer.parse(String.trim(mass)) do
      {value, ""} when value > 0 -> value
      _ -> nil
    end
  end
end