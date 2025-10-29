defmodule AphasiatherapySimptellWeb.Cyclus.ExcerciseAudio do
  use Phoenix.LiveComponent

  require Logger

  def mount(socket) do
    {:ok,
     socket
     |> assign(:target_sentence, nil)
     |> assign(:state, "idle")
     |> assign(:attempt, 1)}
  end

  def update(%{target_sentence: target_sentence}, socket) do
    {:ok, socket |> assign(:target_sentence, target_sentence)}
  end

  def handle_event("start-upload", _params, socket) do
    {:noreply, assign(socket, state: "recording")}
  end

  def handle_event("finished-recording", _params, socket) do
    {:noreply, assign(socket, state: "loading")}
  end

  def handle_event("audio-recording", %{"audio" => byte_list, "target" => target}, socket) do
    audio_binary = :binary.list_to_bin(byte_list)

    case AphasiatherapySimptell.SpeechToText.transcribe_and_match(audio_binary, target) do
      {:correct, _transcript} ->
        send(self(), {:audio_done, audio_binary})
        {:noreply, assign(socket, state: "correct")}

      {:incorrect, _transcript} ->
        if socket.assigns.attempt == 3 do
          send(self(), {:audio_done, audio_binary})
        end

        {:noreply,
         socket
         |> assign(:attempt, socket.assigns.attempt + 1)
         |> assign(state: "incorrect")}

      {:error, reason} ->
        Logger.error("STT error: #{inspect(reason)}")
        {:noreply, assign(socket, state: "error")}
    end
  end

  def handle_event("skip", _params, socket) do
    send(self(), :audio_done)
    {:noreply, assign(socket, state: "correct")}
  end

  def render(assigns) do
    ~H"""
    <div id="audio-component" phx-hook="AudioRecorder" phx-target={@myself} data-target-text={@target_sentence}>
      <!-- "idle" state -->
      <div class={[(if @state == "idle", do: "flex", else: "hidden")] ++ ["flex-col justify-center items-center"]}>
        <div class={[(if @attempt == 1, do: "flex", else: "hidden")] ++ ["flex-col justify-center items-center"]}>
          <p>Goed! 👍</p>
          <p>Zeg het nu zelf en neem het op.</p>
        </div>

        <button
          class={[(if @state != "idle", do: "hidden")] ++ ["start-button text-sm text-white font-bold bg-brand-primary-500 min-w-36 h-10 border border-brand-primary-300 rounded-xl mt-2"]}
          phx-target={@myself}
          phx-click="start-upload"
        >
          Opnemen
        </button>
      </div>


      <!-- "incorrect" state -->
      <div class={[(if @state == "incorrect", do: "flex", else: "hidden")] ++ ["flex-col justify-center items-center"]}>
        <p>Wat je zei klopt niet helemaal. Probeer het nog een keer.</p>
        <p>(poging <%= @attempt %> van 3)</p>

        <button
          class="start-button text-sm text-white font-bold bg-brand-primary-500 min-w-36 h-10 border border-brand-primary-300 rounded-xl mt-2"
          phx-target={@myself}
          phx-click="start-upload"
        >
          Opnemen
        </button>
      </div>

      <!--- "correct" state --->
      <p class={if @state != "correct", do: "hidden"}>Goed! 👍</p>

      <!--- "recording" state --->
      <button
        class={[(if @state != "recording", do: "hidden")] ++ ["stop-button text-sm text-white font-bold bg-brand-secondary-200 min-w-36 h-10 border border-brand-secondary-300 rounded-xl"]}
      >
        Stop
      </button>

      <!--- "loading" state --->
      <button
        class={[(if @state == "loading", do: "flex", else: "hidden")] ++ ["text-sm text-white font-bold bg-neutral-600 min-w-36 h-10 border border-neutral-600 rounded-xl justify-center items-center"]}
      >
        <svg aria-hidden="true" class="w-8 h-8 text-gray-200 animate-spin dark:text-gray-600 fill-white" viewBox="0 0 100 101" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path d="M100 50.5908C100 78.2051 77.6142 100.591 50 100.591C22.3858 100.591 0 78.2051 0 50.5908C0 22.9766 22.3858 0.59082 50 0.59082C77.6142 0.59082 100 22.9766 100 50.5908ZM9.08144 50.5908C9.08144 73.1895 27.4013 91.5094 50 91.5094C72.5987 91.5094 90.9186 73.1895 90.9186 50.5908C90.9186 27.9921 72.5987 9.67226 50 9.67226C27.4013 9.67226 9.08144 27.9921 9.08144 50.5908Z" fill="currentColor"/>
          <path d="M93.9676 39.0409C96.393 38.4038 97.8624 35.9116 97.0079 33.5539C95.2932 28.8227 92.871 24.3692 89.8167 20.348C85.8452 15.1192 80.8826 10.7238 75.2124 7.41289C69.5422 4.10194 63.2754 1.94025 56.7698 1.05124C51.7666 0.367541 46.6976 0.446843 41.7345 1.27873C39.2613 1.69328 37.813 4.19778 38.4501 6.62326C39.0873 9.04874 41.5694 10.4717 44.0505 10.1071C47.8511 9.54855 51.7191 9.52689 55.5402 10.0491C60.8642 10.7766 65.9928 12.5457 70.6331 15.2552C75.2735 17.9648 79.3347 21.5619 82.5849 25.841C84.9175 28.9121 86.7997 32.2913 88.1811 35.8758C89.083 38.2158 91.5421 39.6781 93.9676 39.0409Z" fill="currentFill"/>
        </svg>

        <span class="ml-2">Controleren</span>
      </button>

      <!--- "error" state --->
      <div class={[(if @state == "error", do: "flex", else: "hidden")] ++ ["flex-col justify-center"]}>
        <p class="text-center">De opname in niet gelukt. Probeer het nog een keer.</p>
        <p class="text-center">(poging <%= @attempt %> van 3)</p>

        <button
          class="start-button text-sm text-white font-bold bg-brand-primary-500 min-w-36 h-10 border border-brand-primary-300 rounded-xl m-auto mt-2"
          phx-target={@myself}
          phx-click="start-upload"
        >
          Opnemen
        </button>
      </div>


      <div>
        <p class="text-brand-secondary-200 cursor-pointer mt-4 text-center" phx-click="skip" phx-target={@myself}>Inspreken overslaan</p>
      </div>
    </div>
    """
  end
end
