defmodule AphasiatherapySimptell.Auth.ErrorHandler do
  import Plug.Conn
  use Phoenix.Controller

  def auth_error(conn, {type, _reason}, _opts) do
    conn
    |> put_status(:unauthorized)
    |> put_view(AphasiatherapySimptell.ErrorHTML)
    |> render("401.html", message: to_string(type))
    |> halt()
  end
end
