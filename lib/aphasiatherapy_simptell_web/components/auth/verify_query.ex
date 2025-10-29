defmodule AphasiatherapySimptell.Auth.VerifyQuery do
  import Plug.Conn
  alias Guardian.Plug

  def init(opts), do: opts

  def call(%{params: %{"token" => token}} = conn, opts) do
    put_req_header(conn, "authorization", "Bearer #{token}")
  end

  def call(conn, _opts), do: conn
end
