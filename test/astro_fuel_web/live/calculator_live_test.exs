defmodule AstroFuelWeb.CalculatorLiveTest do
  use AstroFuelWeb.LiveViewCase, async: true

  test "renders calculator and Apollo preset", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "AstroFuel"
    assert html =~ "Total fuel"
    assert html =~ "Mission summary"
    assert html =~ "Mission status"
    refute html =~ "logo.svg"
    refute html =~ "Phoenix Framework"

    view
    |> element("#preset-apollo")
    |> render_click()

    html = render(view)
    assert html =~ "Valid mission"
    assert html =~ "51,898"
    assert html =~ "Launch"
    assert html =~ "Moon"
    assert html =~ "Total launch operations"
    assert html =~ "Total landing operations"
    refute html =~ "Mars mission"
    refute html =~ "Fuel mix by maneuver"

    view |> element("#preset-apollo") |> render_click()

    html = render(view)
    refute html =~ "51,898"
    assert html =~ "No flight path yet"
  end

  test "shows validation error for invalid mass", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view |> element("#preset-apollo") |> render_click()

    view
    |> form("#mission-form", %{equipment_mass: "0"})
    |> render_change()

    assert render(view) =~ "positive"
  end

  test "rejects invalid mission sequence", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view |> element("button", "Add step") |> render_click()

    view
    |> form("#mission-form", %{equipment_mass: "28801"})
    |> render_change()

    html = render(view)
    assert html =~ "end with a landing"
    assert html =~ "Incomplete mission"
    refute html =~ "51,898"
    refute html =~ "Invalid flight path"
  end

  test "shows invalid path guidance", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view |> element("button", "Add step") |> render_click()

    view
    |> form("#steps-form", %{
      "steps" => %{
        "0" => %{"id" => "1", "action" => "land", "planet" => "moon"}
      }
    })
    |> render_change()

    html = render(view)
    assert html =~ "Invalid flight path"
    assert html =~ "Change the first step to Launch"
    assert html =~ "Invalid mission"
  end
end