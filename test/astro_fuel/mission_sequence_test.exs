defmodule AstroFuel.MissionSequenceTest do
  use ExUnit.Case, async: true

  alias AstroFuel.MissionSequence

  describe "validate/1" do
    test "empty path is valid" do
      assert :ok = MissionSequence.validate([])
    end

    test "Apollo 11 path is valid" do
      steps = [
        %{action: "launch", planet: "earth"},
        %{action: "land", planet: "moon"},
        %{action: "launch", planet: "moon"},
        %{action: "land", planet: "earth"}
      ]

      assert :ok = MissionSequence.validate(steps)
    end

    test "must start with launch" do
      steps = [%{action: "land", planet: "moon"}]

      assert {:error, msg} = MissionSequence.validate(steps)
      assert msg =~ "start with a launch" or msg =~ "launch operation"
    end

    test "no consecutive launches" do
      steps = [
        %{action: "launch", planet: "earth"},
        %{action: "launch", planet: "moon"}
      ]

      assert {:error, msg} = MissionSequence.validate(steps)
      assert msg =~ "alternate"
    end

    test "cannot land on same planet as launch" do
      steps = [
        %{action: "launch", planet: "earth"},
        %{action: "land", planet: "earth"}
      ]

      assert {:error, msg} = MissionSequence.validate(steps)
      assert msg =~ "same planet"
    end

    test "launch after land must use landed planet" do
      steps = [
        %{action: "launch", planet: "earth"},
        %{action: "land", planet: "moon"},
        %{action: "launch", planet: "earth"}
      ]

      assert {:error, msg} = MissionSequence.validate(steps)
      assert msg =~ "must launch from"
    end

    test "must end with land" do
      steps = [
        %{action: "launch", planet: "earth"},
        %{action: "land", planet: "moon"},
        %{action: "launch", planet: "moon"}
      ]

      assert {:error, msg} = MissionSequence.validate(steps)
      assert msg =~ "end with a landing"
    end
  end

  describe "default_next_step/1" do
    test "first step is launch from Earth" do
      assert %{action: "launch", planet: "earth"} = MissionSequence.default_next_step([])
    end

    test "after launch from Earth suggests land elsewhere" do
      assert %{action: "land", planet: planet} =
               MissionSequence.default_next_step([%{action: "launch", planet: "earth"}])

      assert planet != "earth"
    end

    test "after land on Moon suggests launch from Moon" do
      assert %{action: "launch", planet: "moon"} =
               MissionSequence.default_next_step([
                 %{action: "launch", planet: "earth"},
                 %{action: "land", planet: "moon"}
               ])
    end
  end
end