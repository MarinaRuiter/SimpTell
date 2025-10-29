defmodule AphasiatherapySimptell.PageController do
  use AphasiatherapySimptell, :controller

  alias Guardian.Permissions, as: GPermissions
  alias Aphasiatherapy.Accounts.Client
  alias Aphasiatherapy.Simptell.ClientCycluses

  def current_user(conn) do
    Aphasiatherapy.Guardian.Plug.current_resource(conn, key: :client)
  end

  def home(conn, _params) do
    with %Client{simptell_active: true} = client <- current_user(conn),
         client_cycluses <- ClientCycluses.list_client_cyclus(client.id) do
      render(conn, :home,
        client: client,
        client_cycluses: client_cycluses
      )
    else
      %Client{simptell_active: false} ->
        conn
        |> put_status(:unauthorized)
        |> text("Simptell not active")

      nil ->
        conn
        |> put_status(:unauthorized)
        |> text("unauthenticated")
    end
  end

  def token_entry(%{params: %{"token" => token}} = conn, _params) do
    with {:ok, claims} <- Aphasiatherapy.Guardian.decode_and_verify(token),
         {:ok, resource} <-
           Aphasiatherapy.Guardian.resource_from_claims(claims) do
      conn
      |> Guardian.Plug.sign_in(Aphasiatherapy.Guardian, resource, %{},
        key: :client,
        permissions: %{client: GPermissions.max()}
      )
      |> redirect(to: ~p"/")
    else
      _res ->
        conn
        |> put_status(:unauthorized)
        |> text("Invalid token")
    end
  end

  def token_entry(conn, _params) do
    # fallback for invalid tokens or direct hits
    conn
    |> put_status(:unauthorized)
    |> text("unauthenticated")
  end

  def logout(conn, _params) do
    client_web_url = Application.get_env(:aphasiatherapy, :client_web_url)

    conn
    |> configure_session(drop: true)
    |> Guardian.Plug.sign_out(Aphasiatherapy.Guardian, key: :client)
    |> put_flash(:info, "You have been logged out!")
    |> redirect(external: client_web_url)
  end
end
