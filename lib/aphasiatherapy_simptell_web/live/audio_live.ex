defmodule AphasiatherapySimptell.AudioLive do
  use AphasiatherapySimptell, :live_view

  require Logger

  def mount(_params, _session, socket) do
    {:ok, assign(socket, target_sentence: "Hello world", status: nil, loading: false)}
  end

  def handle_event("start-upload", _params, socket) do
    {:noreply, assign(socket, loading: true, status: nil)}
  end

  def handle_event("audio-recording", %{"audio" => byte_list, "target" => target}, socket) do
    audio_binary = :binary.list_to_bin(byte_list)

    case AphasiatherapySimptell.SpeechToText.transcribe_and_match(audio_binary, target) do
      {:correct, _transcript} ->
        {:noreply, assign(socket, status: :correct, loading: false)}

      {:incorrect, _transcript} ->
        {:noreply, assign(socket, status: :incorrect, loading: false)}

      {:error, reason} ->
        Logger.error("STT error: #{inspect(reason)}")
        {:noreply, assign(socket, status: :error, loading: false)}
    end
  end
end
