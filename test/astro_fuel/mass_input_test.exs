defmodule AstroFuel.MassInputTest do
  use ExUnit.Case, async: true

  alias AstroFuel.MassInput

  test "parse/1" do
    assert MassInput.parse("28801") == 28_801
    assert MassInput.parse(" 100 ") == 100
    assert MassInput.parse("") == nil
    assert MassInput.parse("0") == nil
    assert MassInput.parse("abc") == nil
  end
end