defmodule AstroFuelWeb.PageControllerTest do
  use AstroFuelWeb.ConnCase

  test "GET / redirects to live calculator", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "AstroFuel"
  end
end
