defmodule Mejakita.Repo do
  use Ecto.Repo,
    otp_app: :mejakita,
    adapter: Ecto.Adapters.Postgres
end
