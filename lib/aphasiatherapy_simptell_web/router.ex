defmodule AphasiatherapySimptell.Router do
  use AphasiatherapySimptell, :router

  pipeline :browser do
    plug(:accepts, ["html"])
    plug(:fetch_session)
    plug(:fetch_live_flash)
    plug(:put_root_layout, html: {AphasiatherapySimptell.Layouts, :root})
    plug(:protect_from_forgery)
    plug(:put_secure_browser_headers)
  end

  pipeline :token_entry do
    plug(AphasiatherapySimptell.Auth.TokenPipeline)
  end

  pipeline :auth do
    plug(AphasiatherapySimptell.Auth.Pipeline)
  end

  pipeline :api do
    plug(:accepts, ["json"])
  end

  scope "/", AphasiatherapySimptell do
    pipe_through([:browser, :token_entry])

    get("/entry", PageController, :token_entry)
  end

  scope "/", AphasiatherapySimptell do
    pipe_through([:browser, :auth])

    get("/", PageController, :home)

    live("/audio-poc", AudioLive)
    live("/cyclus", CyclusLive)

    get("logout", PageController, :logout)
  end
end
