defmodule AphasiatherapySimptellWeb.Components.AudioPlayer do
  @moduledoc """
  Audioplayer for playing a sound.
  TODO: add better doc explaining the implementation
  """
  alias Phoenix.LiveView.JS
  use AphasiatherapySimptell, :live_view
  import AphasiatherapySimptellWeb.Components.Icons

  attr(:src, :string, doc: "source of the audio to be played")

  def render(assigns) do
    ~H"""
    <div class="audio-player-container">
      <audio id="audio-player">
        <source src={@src} type="audio/mp3" /> Your browser does not support the audio element.
      </audio>

      <div
        id="audio-idle"
        class="audio-controls-container flex gap-4 items-center cursor-pointer"
        phx-click={play_audio()}
      >
        <button><.start_playing_icon /></button><span class="text-neutral-700">Luisteren</span>
      </div>

      <div
        id="audio-playing"
        class="audio-controls-container flex gap-4 items-center cursor-progress hidden"
      >
        <button><.is_playing_icon /></button><span class="text-neutral-700">Aan het afspelen</span>
      </div>
    </div>
    """
  end

  def play_audio(js \\ %JS{}) do
    js
    |> JS.add_class("hidden", to: "#audio-idle")
    |> JS.remove_class("hidden", to: "#audio-playing")
    |> JS.dispatch("simptell:play_audio", to: "#audio-player")
  end

  def mount(_params, _session, socket) do
    {:ok, assign(socket, target_sentence: "Hello world", status: nil, loading: false)}
  end
end
