defmodule AstroFuelWeb.LiveViewCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint AstroFuelWeb.Endpoint

      use AstroFuelWeb, :verified_routes

      import Phoenix.ConnTest
      import Phoenix.LiveViewTest
      import AstroFuelWeb.LiveViewCase
    end
  end

  setup _tags do
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end