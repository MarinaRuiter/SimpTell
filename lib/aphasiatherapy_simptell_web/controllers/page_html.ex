defmodule AphasiatherapySimptell.PageHTML do
  use AphasiatherapySimptell, :html

  embed_templates("page_html/*")

  def aphasiatherapy_client_web_url do
    Application.get_env(:aphasiatherapy, :client_web_url)
  end
end
