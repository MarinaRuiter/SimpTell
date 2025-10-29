defmodule AphasiatherapySimptell.Layouts do
  use AphasiatherapySimptell, :html

  embed_templates("layouts/*")

  def client(conn), do: Aphasiatherapy.Guardian.Plug.current_resource(conn, key: :client)
end
