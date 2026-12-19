defmodule AstroFuel.FuelTest do
  use ExUnit.Case, async: true

  alias AstroFuel.Fuel

  describe "step_fuel/3" do
    test "Apollo 11 land on Earth (equipment only)" do
      assert Fuel.step_fuel(28_801, :land, :earth) == 13_447
    end

    test "fuel breakdown for land on Earth" do
      assert Fuel.step_breakdown(28_801, :land, :earth) == [9278, 2960, 915, 254, 40]
    end
  end

  describe "mission_fuel/2" do
    test "Apollo 11 mission" do
      steps = [
        %{action: :launch, planet: :earth},
        %{action: :land, planet: :moon},
        %{action: :launch, planet: :moon},
        %{action: :land, planet: :earth}
      ]

      assert Fuel.mission_fuel(28_801, steps) == {:ok, 51_898}
    end

    test "Mars mission" do
      steps = [
        %{action: :launch, planet: :earth},
        %{action: :land, planet: :mars},
        %{action: :launch, planet: :mars},
        %{action: :land, planet: :earth}
      ]

      assert Fuel.mission_fuel(14_606, steps) == {:ok, 33_388}
    end

    test "passenger ship mission" do
      steps = [
        %{action: :launch, planet: :earth},
        %{action: :land, planet: :moon},
        %{action: :launch, planet: :moon},
        %{action: :land, planet: :mars},
        %{action: :launch, planet: :mars},
        %{action: :land, planet: :earth}
      ]

      assert Fuel.mission_fuel(75_432, steps) == {:ok, 212_161}
    end

    test "string mass and step params from the form" do
      steps = [
        %{"action" => "launch", "planet" => "earth"},
        %{"action" => "land", "planet" => "moon"}
      ]

      assert Fuel.mission_fuel("28801", steps) == {:ok, 22_380}
    end

    test "rejects invalid mass" do
      assert match?({:error, _}, Fuel.mission_fuel(0, []))
      assert match?({:error, _}, Fuel.mission_fuel("abc", []))
    end

    test "Apollo 11 plan lists each leg in flight order" do
      steps = [
        %{action: :launch, planet: :earth},
        %{action: :land, planet: :moon},
        %{action: :launch, planet: :moon},
        %{action: :land, planet: :earth}
      ]

      assert {:ok, %{total: 51_898, legs: legs}} = Fuel.mission_plan(28_801, steps)
      assert Enum.sum(Enum.map(legs, & &1.fuel)) == 51_898
      assert List.last(legs) == %{action: :land, planet: :earth, fuel: 13_447, mass_in: 28_801}
    end
  end
end