# AstroFuel

Phoenix LiveView mission planner for the [Elixir challenge](https://github.com/AmrEssamWew/astro_fuel): set spacecraft **dry mass**, build a flight path of **launch** and **land** steps on Earth, Moon, and Mars, and see **total fuel** update as you edit.

Fuel math matches the brief—each maneuver uses local gravity and nested fuel layers (fuel needed to carry more fuel). The UI validates mission order (launch/land alternation, sensible planet continuity) and only shows a total when the path is **valid** and ends with **land**.

## Stack

- Elixir / OTP (no database)
- Phoenix & LiveView
- Tailwind CSS

## Prerequisites

Install [Elixir](https://elixir-lang.org/install.html) and Erlang/OTP (Phoenix 1.7+). Node is used only for asset tooling during `mix setup`.

## Run locally

```bash
mix setup
mix phx.server
```

Open [http://localhost:4000](http://localhost:4000).

**Quick check:** click **Load Apollo 11** on the home page — spacecraft mass **28,801 kg** and the Earth → Moon → Earth path should show **51,898 kg** total fuel.

Tests:

```bash
mix test
```

## Official scenarios (expected totals)

These match `test/astro_fuel/fuel_test.exs`. Build the same paths in the UI (or rely on tests in CI).

| Mission | Dry mass (kg) | Path | Total fuel (kg) |
|---------|---------------|------|-----------------|
| Apollo 11 | 28,801 | Earth launch → Moon land → Moon launch → Earth land | **51,898** |
| Mars round trip | 14,606 | Earth launch → Mars land → Mars launch → Earth land | **33,388** |
| Passenger ship | 75,432 | Earth → Moon → Mars → Earth (launch/land at each body) | **212,161** |

Mars and passenger missions are not UI presets; use **Add step** or extend `AstroFuelWeb.Calculator.Presets` if you want one-click examples.

## Mission rules (UI + domain)

- Path must **start with launch** and **end with land** before fuel is calculated.
- Launch and land **alternate**; you cannot launch twice in a row from the same logic.
- Planet continuity is enforced (e.g. you land where you arrived, then launch from that surface).
- Invalid or incomplete paths show guidance under **Flight path**; the total fuel card stays **—** until the mission is valid.

## Project layout

| Area | Location |
|------|----------|
| Fuel engine | `lib/astro_fuel/fuel.ex` — `step_fuel/3`, `mission_plan/2`, breakdown helpers |
| Planets & gravity | `lib/astro_fuel/planets.ex` |
| Sequence validation | `lib/astro_fuel/mission_sequence.ex` |
| Mass parsing | `lib/astro_fuel/mass_input.ex` |
| LiveView (events & state) | `lib/astro_fuel_web/live/calculator_live.ex` |
| UI presentation | `lib/astro_fuel_web/calculator/presenter.ex`, `presets.ex` |
| UI components | `lib/astro_fuel_web/components/calculator/` — config, flight path timeline, sidebar, page shell |
| Formatting | `lib/astro_fuel_web/calculator/format.ex` |
| Styles | `assets/css/app.css` |

Domain logic lives under `lib/astro_fuel/`; the LiveView handles events and assigns, **Presenter** prepares display data, and **function components** hold the HEEx for each section.