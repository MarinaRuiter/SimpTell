defmodule AphasiatherapySimptellWeb.AudioPlayer do
  @moduledoc """
  Audioplayer for playing a sound.
  TODO: add better doc explaining the implementation
  """
  use AphasiatherapySimptell, :live_component

  import AphasiatherapySimptellWeb.Components.Icons

  @impl true
  def mount(socket) do
    {:ok, socket |> assign(playing: false) |> assign(has_played: false)}
  end

  @impl true
  def update(assigns, socket) do
    if assigns[:autoplay] do
      {:ok,
       socket
       |> assign(assigns)
       |> push_event("start_audio", %{id: "audio-element-#{assigns.id}"})}
    else
      {:ok, assign(socket, assigns)}
    end
  end

  @impl true
  def handle_event("play", _, socket) do
    {:noreply, assign(socket, playing: true)}
  end

  @impl true
  def handle_event("ended", _, socket) do
    {:noreply, socket |> assign(playing: false) |> assign(:has_played, true)}
  end

  @impl true
  def handle_info({:force_play, id}, socket) do
    {:noreply, socket |> push_event("start_audio", %{id: "audio-element-#{id}"})}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div id={"audio-player-#{@id}"} phx-hook="AudioPlayer">
      <button
        class="flex items-center space-x-2"
        phx-target={@myself}
        id={"audio-btn-#{@id}"}
      >
        <%= case {@playing, @has_played} do %>
          <%= {true, _} -> %>
            <.is_playing_icon />
            <span class="text-gray-500">Aan het afspelen</span>

          <%= {false, true} ->  %>
            <.start_playing_icon />
            <span class="text-sky-500 hover:text-sky-400">Opnieuw luisteren</span>

          <%= {false, false} -> %>
            <.start_playing_icon />
            <span class="text-sky-500 hover:text-sky-400">Luisteren</span>
        <% end %>
      </button>
      <audio
        id={"audio-element-#{@id}"}
        src={@src}
        phx-hook="AudioPlayerAudio"
        phx-target={@myself}
        preload="auto"
        phx-update="ignore"
        data-autoplay={@autoplay}
      />
    </div>
    """
  end
end
