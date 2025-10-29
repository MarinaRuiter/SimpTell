defmodule AphasiatherapySimptell.Auth.TokenPipeline do
  use Guardian.Plug.Pipeline, otp_app: :aphasiatherapy_simptell

  # plug(AphasiatherapySimptell.Auth.VerifyQuery, key: :client)
  # plug(Guardian.Plug.VerifySession, key: :client)
  # plug(Guardian.Plug.VerifyHeader, claims: %{"typ" => "access"}, key: :client)
  # plug(Guardian.Plug.EnsureAuthenticated, key: :client)
  # plug(Guardian.Plug.LoadResource, allow_blank: false, key: :client)
end
