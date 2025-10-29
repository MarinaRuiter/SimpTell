defmodule AphasiatherapySimptellWeb.Components.HelpDialog do
  @moduledoc """
  The help menu in the upper right corner.

  We manually add and remove classes for showing the correct button state of the help dialog. Usually you'd use `JS.show` or `JS.hide`.
  But in our case this adds a `display: block;` style which overwrites the `flex` display we need.

  The anchoring is provided by `/vendor/dropdown.min.css` from DaisyUI.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS

  import AphasiatherapySimptellWeb.Components.Icons
  alias AphasiatherapySimptellWeb.AudioPlayer

  attr(:help_text, :string, required: true)
  attr(:audio_src, :string, default: nil)
  attr(:state, :string)

  def help_dialog(assigns) do
    ~H"""
    <div class="help-dialog-container absolute top-16 right-6">
      <div id="help-dialog" class="dropdown dropdown-end">
        <div
          id="open-help-dialog"
          tabindex="0"
          role="button"
          class="flex gap-2 text-brand-secondary-200"
          phx-click={open_help_dialog()}
        >
          <.info_icon /><span>Hulp</span>
        </div>
        <div
          id="close-help-dialog"
          tabindex="0"
          role="button"
          class="flex gap-2 text-brand-secondary-200 hidden"
        >
          <.close_info_icon />
          <span>Sluiten</span>
        </div>
        <div
          tabindex="0"
          class="dropdown-content bg-white rounded-lg z-1 w-[227px] p-6 mt-2 shadow-lg"
          phx-click-away={close_help_dialog()}
        >
          <p class="text-left mb-4"><%= @help_text %></p>
          <.live_component module={AudioPlayer} id={@state} src={@audio_src} autoplay={false} />
        </div>
      </div>
    </div>
    """
  end

  def open_help_dialog(js \\ %JS{}) do
    js
    |> JS.add_class("hidden", to: "#open-help-dialog")
    |> JS.remove_class("hidden", to: "#close-help-dialog")
    |> JS.add_class("dropdown-open", to: "#help-dialog")
  end

  def close_help_dialog(js \\ %JS{}) do
    js
    |> JS.remove_class("hidden", to: "#open-help-dialog")
    |> JS.add_class("hidden", to: "#close-help-dialog")
    |> JS.remove_class("dropdown-open", to: "#help-dialog")
  end
end
