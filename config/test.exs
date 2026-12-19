import Config

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :astro_fuel, AstroFuelWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "oGPqJj/vfu0TOTWVPX5Lt56eJoxQ83UQ8UFyWr5zfXCPcpqhfloq7oC3G7qudp3k",
  server: false

# In test we don't send emails
config :astro_fuel, AstroFuel.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true
