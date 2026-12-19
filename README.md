# AstroFuel

A Phoenix LiveView app for planning interplanetary missions and calculating total fuel. You set spacecraft dry mass, build a flight path of launch and land steps on Earth, Moon, and Mars, and see fuel totals update as you edit the mission.

Fuel math follows the challenge spec: each maneuver uses planet gravity plus nested fuel (fuel needed to lift more fuel). The mission path must alternate launch and land, start with launch, end with land, and respect planet continuity rules enforced in the UI.

## Stack

- Elixir / OTP
- Phoenix & LiveView (no database)
- Tailwind CSS

## Run locally

```bash
mix setup
mix phx.server
```

Open [http://localhost:4000](http://localhost:4000).

Run tests:

```bash
mix test
```

## Project layout

| Area | Location |
|------|----------|
| Fuel & mission planning | `lib/astro_fuel/` (`fuel.ex`, `mission_sequence.ex`, `planets.ex`) |
| Web UI | `lib/astro_fuel_web/live/calculator_live.ex` |

