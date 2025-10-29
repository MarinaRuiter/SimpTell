defmodule AphasiatherapySimptellWeb.Cyclus.ExcerciseOrder do
  use AphasiatherapySimptell, :live_component

  alias AphasiatherapySimptell.Validator

  @impl true
  def mount(socket) do
    {:ok,
     socket
     |> assign(:words, [])
     |> assign(:word_images, [])
     |> assign(:selectable, [])
     |> assign(:selected, [])
     |> assign(:state, "selecting")
     |> assign(:verb_error, false)}
  end

  @impl true
  def update(%{words: words, word_images: word_images}, socket) do
    {:ok,
     socket
     |> assign(:words, words |> Enum.shuffle())
     |> assign(:selectable, words)
     |> assign(:selected, words |> Enum.map(fn _ -> nil end))
     |> assign(:state, "selecting")
     |> assign(:verb_error, false)
     |> assign(:word_images, word_images)}
  end

  def update(%{words: words}, socket) do
    update(%{words: words, word_images: socket.assigns.word_images}, socket)
  end

  # When a verb error is made as first word we update the component after 1 sec.
  # We tell the parent a mistake is made and then reset the words via update
  def update(%{event: "verb_error"}, socket) do
    Process.sleep(1000)

    send(
      self(),
      {:word_order_validated, socket.assigns.selected |> Enum.reject(&is_nil(&1)), "invalid",
       "verb"}
    )

    update(%{words: socket.assigns.words, word_images: socket.assigns.word_images}, socket)
  end

  @impl
  def handle_event("handle_select_word", %{"id" => id}, socket) do
    word = Enum.find(socket.assigns.selectable, &(&1.id == id))
    first_empty_index = Enum.find_index(socket.assigns.selected, &is_nil/1)

    if not is_nil(first_empty_index) do
      new_selected = List.replace_at(socket.assigns.selected, first_empty_index, word)
      new_selectable = Enum.reject(socket.assigns.selectable, &(&1.id == id))

      socket =
        socket
        |> assign(:selected, new_selected)
        |> assign(:selectable, new_selectable)
        |> assign_validated_state(new_selected)

      # validate selected verb when not finished selecting
      # assign error state for verb when a mistake is found
      socket =
        if word.constituent == "verb" && socket.assigns.state == "selecting" do
          case validate_verb(new_selected, new_selectable) do
            {:error, _} ->
              assign(socket, :verb_error, true)

            _ ->
              socket
          end
        else
          socket
        end

      {:noreply, socket}
    else
      {:noreply, socket}
    end
  end

  @impl
  def handle_event("handle_deselect_word", %{"id" => id}, socket) do
    selected_index =
      Enum.find_index(socket.assigns.selected, fn word ->
        word && word.id == id
      end)

    if selected_index do
      word = Enum.at(socket.assigns.selected, selected_index)
      new_selected = List.replace_at(socket.assigns.selected, selected_index, nil)
      new_selectable = socket.assigns.selectable ++ [word]

      {:noreply,
       socket
       |> assign(:selected, new_selected)
       |> assign(:selectable, new_selectable)}
    else
      {:noreply, socket}
    end
  end

  defp assign_validated_state(socket, selected) do
    if Enum.all?(selected, & &1) do
      case Validator.check_order(selected) do
        :valid ->
          send(self(), {:word_order_validated, selected, "valid", nil})
          assign(socket, :state, "valid")

        {:invalid, _, _} ->
          send(self(), {:word_order_validated, selected, "invalid", nil})
          assign(socket, :state, "invalid")
      end
    else
      socket
    end
  end

  # @doc """
  # Validates when a verb is selected. If an invalid state is returned
  # regarding verbs, push the verb error to the parent
  # If no invalid state is found ON THE VERB, or if the state is set to
  # :valid/:invalid, do not send any errors
  #
  # We fill the sentence with all unselected words to see if the placement
  # of the verb will lead to errors in relation to the unselected words.
  #
  # filters out all nil values
  # """
  defp validate_verb(selected, selectable) do
    selected
    |> Enum.filter(& &1)
    |> validate_before_verb()
    |> then(fn
      {:ok, words} -> {:ok, [List.last(words)] ++ selectable}
      res -> res
    end)
    |> validate_after_verb()
  end

  defp validate_before_verb(words) do
    case Validator.check_order(words) do
      {:invalid, "verb", _} ->
        send_update(__MODULE__, id: "exercise-order", event: "verb_error")
        {:error, words}

      res ->
        {:ok, words}
    end
  end

  defp validate_after_verb({:ok, words}) do
    case Validator.check_order(words) do
      {:invalid, "verb", _} ->
        send_update(__MODULE__, id: "exercise-order", event: "verb_error")
        {:error, words}

      {:invalid, _, "Cannot come after a verb"} ->
        send_update(__MODULE__, id: "exercise-order", event: "verb_error")
        {:error, words}

      res ->
        {:ok, words}
    end
  end

  defp validate_after_verb(res), do: res

  @impl true
  def render(assigns) do
    ~H"""
    <div class="flex flex-col gap-4">
      <%!-- Selectable items  --%>
      <div class="w-[832px] flex gap-4">
        <.word_card
          :for={word <- @words}
          word={Enum.find(@selectable, fn s -> s.id == word.id end)}
          target={@myself}
          image={@word_images |> Enum.find_value(@word_images, fn {word_id, image} ->
            if word.id == word_id, do: image, else: nil
          end)}
          disabled={@verb_error}
        />
      </div>

      <%!-- Chosen items --%>
      <div class="w-[832px] flex gap-4">
        <%= for { word, idx } <- Enum.with_index(@selected) do %>
          <.selected_word_card
            word={word}
            idx={idx}
            state={selected_card_state(@state, @verb_error, word)}
            target={@myself}
            image={@word_images |> Enum.find_value(@word_images, fn {word_id, image} ->
              if word && word.id == word_id, do: image, else: nil
            end)}
          />
        <% end %>
      </div>
    </div>
    """
  end

  defp selected_card_state("selecting", true, %{constituent: "verb"}), do: "invalid"
  defp selected_card_state("selecting", true, _word), do: "disabled"
  defp selected_card_state(state, _position, _word), do: state

  ##############
  # COMPONENTS #
  ##############

  attr(:idx, :integer, required: true, doc: "index of the card in its row")
  attr(:word, :map, default: nil, doc: "Contains all the information about the word itself.")
  attr(:target, :any)
  attr(:image, :string)

  attr(:state, :string,
    required: true,
    doc: "selecting | valid | invalid | disabled"
  )

  def selected_word_card(assigns) do
    ~H"""
    <%= case @state do %>
      <% "selecting" -> %>
        <%= if @word do %>
          <div
            class="selected-word-card bg-white rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-600 cursor-pointer"
            phx-click="handle_deselect_word"
            phx-value-id={@word.id}
            phx-target={@target}
          >
            <div class="image-container bg-neutral-500 max-w-44 h-[126px] rounded-md p-2">
              <img src={@image} class="rounded-md mx-auto max-h-full max-w-full" />
            </div>
          </div>
        <% else %>
          <div class="selected-word-card bg-neutral-500 rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-200">
            <%= @idx + 1 %>
          </div>
        <% end %>

      <% "disabled" -> %>
        <%= if @word do %>
          <div
            class="selected-word-card bg-white rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border-2 border-natural-600 cursor-not-allowed"
          >
            <div class="image-container relative bg-neutral-500 max-w-44 h-[126px] rounded-md p-2">
              <img src={@image} class="rounded-md mx-auto max-h-full max-w-full" />
            </div>
          </div>
        <% else %>
          <div class="selected-word-card bg-neutral-500 rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-200">
            <%= @idx + 1 %>
          </div>
        <% end %>

      <% "valid" -> %>
        <div class="selected_word_card bg-white rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border-2 border-success-500">
          <div class="image-container relative bg-neutral-500 max-w-44 h-[126px] rounded-md p-2">
            <.card_indicator variant="success" />
            <img src={@image} class="rounded-md mx-auto max-h-full max-w-full" />
          </div>
        </div>

      <% "invalid" -> %>
        <div class="selected_word_card bg-white rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border-2 border-danger-500">
          <div class="image-container relative bg-neutral-500 max-w-44 h-[126px] rounded-md p-2">
            <.card_indicator variant="error" />
            <img src={@image} class="rounded-md mx-auto max-h-full max-w-full" />
          </div>
        </div>
    <% end %>
    """
  end

  attr(:word, :map,
    required: false,
    doc: "Contains all the information about the word itself"
  )

  attr(:image, :string)
  attr(:target, :any)
  attr(:disabled, :boolean)

  def word_card(assigns) do
    card_content = ~H"""
        <div class="image-container bg-neutral-500 max-w-44 h-[126px] rounded-md p-2">
          <img src={@image} class="rounded-md mx-auto max-h-full max-w-full" />
        </div>
        <div class="text-center">
          <p :for={word <- @word.word_forms} class="text-sm py-0.5">
            <%= word.text %>
          </p>
        </div>
    """

    ~H"""
    <%= cond do %>
      <%= @word && @disabled -> %>
        <div
          class="answer-card bg-white rounded-xl shadow-lg h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-600 cursor-not-allowed flex flex-col"
        >
        <%= card_content %>
        </div>

      <%= @word -> %>
        <div
          class="answer-card bg-white rounded-xl shadow-lg h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-600 cursor-pointer flex flex-col"
          phx-click="handle_select_word"
          phx-value-id={@word.id}
          phx-target={@target}
        >
          <%= card_content %>
        </div>

      <% true -> %>
        <div class="answer-card empty bg-neutral-500 rounded-xl h-60 min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-200">
        </div>
    <% end %>
    """
  end
end
