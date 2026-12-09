defmodule MejakitaWeb.PageController do
  use MejakitaWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
