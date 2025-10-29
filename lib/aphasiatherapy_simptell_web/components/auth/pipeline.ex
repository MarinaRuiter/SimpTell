defmodule AphasiatherapySimptell.Auth.Pipeline do
  use Guardian.Plug.Pipeline, otp_app: :aphasiatherapy_simptell

  plug(Guardian.Plug.VerifySession, key: :client)
  plug(Guardian.Plug.EnsureAuthenticated, key: :client)
  plug(Guardian.Plug.LoadResource, allow_blank: false, key: :client)
end
