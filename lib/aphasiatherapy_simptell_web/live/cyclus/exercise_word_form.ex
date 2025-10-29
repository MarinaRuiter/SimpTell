defmodule AphasiatherapySimptellWeb.Cyclus.ExcerciseWordForm do
  use AphasiatherapySimptell, :live_component

  @impl true
  def mount(socket) do
    {:ok,
     socket
     |> assign(:words, [])
     |> assign(:word_images, [])
     |> assign(:active_index, 0)
     |> assign(:state, "selecting")
     |> assign(:correct_answers, %{})
     |> assign(:attempts, %{})
     |> assign(:failed_word_id, nil)
     |> assign(:adeptivity_preposition, false)
     |> assign(:adeptivity_article, false)}
  end

  @doc """
  Gets passed a list of words, preordered based on the previous step, and a list of matching images
  Images is a separate list due to multiple copies of the word list floating around
  We shuffle the word_forms a.k.a. the options
  """
  def update(
        %{
          words: words,
          word_images: word_images,
          adeptivity_preposition: adp,
          adeptivity_article: ada
        },
        socket
      ) do
    {:ok,
     socket
     |> assign(:word_images, word_images)
     |> assign(:words, words |> Enum.map(&Map.put(&1, :word_forms, Enum.shuffle(&1.word_forms))))
     |> assign(:adeptivity_preposition, adp)
     |> assign(:adeptivity_article, ada)
     |> maybe_autoselect_next_valid_form()}
  end

  @doc """
  Simple flag that triggers a new attempt of a word. Mostly made for mistakes in verbs
  """
  def update(%{retry: true}, socket) do
    word = Enum.at(socket.assigns.words, socket.assigns.active_index)

    {:ok,
     socket
     |> assign(:failed_word_id, nil)
     |> assign(:attempts, Map.put(socket.assigns.attempts, word.id, []))}
  end

  @doc """
  Selecting a word_form leads to a variaty of different outcomes. We find the selected word and chosen form and create a new value for the attemps.
  Attempts are stored like this:

  attempts: %{
    "84af0720-2b7d-4eed-a305-11307784c1c6" => [
      %Aphasiatherapy.Simptell.WordForm{},
      %Aphasiatherapy.Simptell.WordForm{}
    ],
    "8aac7bb7-ccee-4888-9789-b4d6e7179d85" => [
      %Aphasiatherapy.Simptell.WordForm{}
    ]
  }
  """
  def handle_event("select_word_form", %{"word-id" => word_id, "form-id" => form_id}, socket) do
    active_word = Enum.at(socket.assigns.words, socket.assigns.active_index)
    selected_word_form = Enum.find(active_word.word_forms, &(&1.id == form_id))

    updated_attempts =
      Map.update(socket.assigns.attempts, active_word.id, [selected_word_form], fn attempts ->
        [selected_word_form | attempts]
      end)

    cond do
      # CASE 1: Word is a verb → immediately fail
      # The word is failed and we update the parent with the mistake directly
      # Store failed attempt
      active_word.constituent == "verb" && selected_word_form.is_valid == false ->
        send(self(), {:word_form_answer, :failed, :verb, selected_word_form.text})

        {:noreply,
         socket
         |> assign(:failed_word_id, active_word.id)
         |> assign(:attempts, updated_attempts)}

      # CASE 2: A Valid is found
      # Previous attempts on this word might be incorrect, check these before updating parent
      # Update parent with `word_form_finished` when all words are filled in
      selected_word_form.is_valid ->
        mistakes = Map.get(updated_attempts, active_word.id, []) |> Enum.reject(& &1.is_valid)

        new_correct_answers =
          Map.put(socket.assigns.correct_answers, active_word.id, selected_word_form)

        # send both the correct form and all mistakes
        send(
          self(),
          {:word_form_answer, :success,
           %{new_correct_answers: new_correct_answers, mistakes: mistakes}}
        )

        if new_correct_answers |> Map.keys() |> Enum.count() ==
             socket.assigns.words |> Enum.count() do
          send(self(), {:word_form_finished, new_correct_answers})
        end

        {:noreply,
         socket
         |> assign(
           :correct_answers,
           new_correct_answers
         )
         |> assign(:active_index, socket.assigns.active_index + 1)
         |> assign(:failed_word_id, nil)
         |> assign(:attempts, updated_attempts)
         |> maybe_autoselect_next_valid_form()}

      # CASE 3: Word form selected is invalid (but not verb)
      # Indicator should be shown but no update needs to be send
      # Attempt is stored to later evaluate what to send to parent
      true ->
        {:noreply, assign(socket, :attempts, updated_attempts)}
    end
  end

  # When adeptivity rules are enabled we autoselect A correct word (there can be multiple)
  # This is then passed as the selection, the parent will not count it when the rule is enabled
  # Can be called after updating active_index
  defp maybe_autoselect_next_valid_form(socket) do
    word = Enum.at(socket.assigns.words, socket.assigns.active_index)

    cond do
      # There is no word, likely because all words have been answered. Do nothing
      is_nil(word) ->
        socket

      # The next word has prepositions
      socket.assigns.adeptivity_preposition and Enum.any?(word.word_forms, & &1.has_preposition) ->
        autoselect_valid_form(socket, word, :preposition)

      # the next word has articles
      socket.assigns.adeptivity_article and Enum.any?(word.word_forms, & &1.has_article) ->
        autoselect_valid_form(socket, word, :article)

      # the next word has only one option
      Enum.count(word.word_forms) == 1 ->
        autoselect_valid_form(socket, word)

      # Next word has to be answered, do nothing
      true ->
        socket
    end
  end

  defp autoselect_valid_form(socket, word, type \\ :default) do
    valid_select = fn word_form ->
      case type do
        :preposition -> word_form.is_valid && word_form.has_preposition
        :article -> word_form.is_valid && !word_form.has_article
        :default -> word_form.is_valid
      end
    end

    valid_form = Enum.find(word.word_forms, &valid_select.(&1))

    new_correct_answers =
      Map.put(socket.assigns.correct_answers, word.id, valid_form)

    updated_attempts =
      Map.update(socket.assigns.attempts, word.id, [valid_form], fn attempts ->
        [word | attempts]
      end)

    if new_correct_answers |> Map.keys() |> Enum.count() ==
         socket.assigns.words |> Enum.count() do
      send(self(), {:word_form_finished, new_correct_answers})
    end

    socket
    |> assign(:correct_answers, new_correct_answers)
    |> assign(:attempts, updated_attempts)
    |> assign(:active_index, socket.assigns.active_index + 1)
    |> maybe_autoselect_next_valid_form()
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="w-[832px] flex gap-4">
      <%= for {word, idx} <- Enum.with_index(@words) do %>
        <.word_form_card
          word={word}
          word_card_state={card_state(idx, @active_index)}
          attempts={@attempts}
          correct_form={@correct_answers[word.id]}
          target={@myself}
          failed_word_id={@failed_word_id}
          image={@word_images |> Enum.find_value(@word_images, fn {word_id, image} ->
            if word.id == word_id, do: image, else: nil
          end)}
        />
      <% end %>
    </div>
    """
  end

  defp card_state(idx, active_index) when idx == active_index, do: "active"
  defp card_state(idx, active_index) when idx > active_index, do: "inactive"
  defp card_state(idx, active_index) when idx < active_index, do: "answered"

  ##############
  # COMPONENTS #
  ##############

  attr(:word, :map)
  attr(:word_card_state, :string, doc: "active | answered | inactive")
  attr(:correct_form, :map, default: nil)
  attr(:attempts, :map, default: %{})
  attr(:target, :any)
  attr(:image, :string)
  attr(:failed_word_id, :string)

  def word_form_card(assigns) do
    ~H"""
    <div class="text-center flex flex-col gap-2">
      <div class="answer-card bg-white rounded-xl shadow-lg min-w-44 max-w-46 px-2 pt-2 pb-3 border border-neutral-600 flex flex-col gap-2">
        <div class="image-container relative bg-neutral-500 max-w-44 h-[126px] rounded-md p-2">
          <img src={@image} class="rounded-md mx-auto max-h-full max-w-full" />

          <.indicator
            correct={@correct_form != nil}
            failed_word_id={@failed_word_id}
            word={@word}
            attempts={@attempts}
            active={@word_card_state == "active"}
          />
        </div>

        <%= case @word_card_state do %>
          <% "active" -> %>
            <%= for form <- @word.word_forms do %>
              <%= if @failed_word_id == @word.id do %>
                <!-- active but word is failed --->
                <.word_form_option
                    word_form={form}
                    state={if word_option_in_attempt(@attempts, @word, form), do: "incorrect", else: "disabled"}
                    word={@word}
                    target={@target}
                  />
              <% else %>
                <!-- active --->
                <.word_form_option
                  word_form={form}
                  state={if word_option_in_attempt(@attempts, @word, form), do: "incorrect", else: "idle"}
                  word={@word}
                  target={@target}
                />
              <% end %>
            <% end %>

          <% "answered" -> %>
            <.word_form_option word_form={@correct_form} state="answered" />

          <% "inactive" -> %>
            <div class="h-[1rem]"></div>
        <% end %>
      </div>
    </div>
    """
  end

  defp word_option_in_attempt(attempts, word, form),
    do: attempts |> Map.get(word.id, []) |> Enum.find(fn %{id: id} -> id == form.id end)

  attr(:word_form, :map)
  attr(:state, :string, doc: "answered | incorrect | idle")
  attr(:word, :map, default: nil)
  attr(:target, :any, default: nil)

  def word_form_option(assigns) do
    case assigns.state do
      "answered" ->
        ~H"""
          <button class="text-sm rounded-lg py-0.5 w-full border border-success-500 text-success-500 font-bold">
            <%= @word_form.text %>
          </button>
        """

      "incorrect" ->
        ~H"""
          <button
            class="text-sm rounded-lg py-0.5 w-full border border-danger-500 text-danger-500 line-through"
          >
            <%= @word_form.text %>
          </button>
        """

      "idle" ->
        ~H"""
          <button
            class="text-sm rounded-lg py-0.5 w-full border border-brand-primary-700 text-brand-primary-700"
            phx-click="select_word_form"
            phx-value-word-id={@word.id}
            phx-value-form-id={@word_form.id}
            phx-target={@target}
          >
            <%= @word_form.text %>
          </button>
        """

      "disabled" ->
        ~H"""
          <button
            class="text-sm rounded-lg py-0.5 w-full border disabled"
            disabled
          >
            <%= @word_form.text %>
          </button>
        """
    end
  end

  attr(:word, :map)
  attr(:attempts, :map, default: %{})
  attr(:failed_word_id, :string)
  attr(:correct, :boolean)
  attr(:active, :boolean)

  def indicator(assigns) do
    cond do
      assigns.correct == true ->
        ~H"""
          <.card_indicator variant="success" />
        """

      assigns.failed_word_id == assigns.word.id ->
        ~H"""
          <.card_indicator variant="error" />
        """

      Map.has_key?(assigns.attempts, assigns.word.id) and assigns.attempts[assigns.word.id] != [] ->
        ~H"""
        """

      true ->
        ~H"""
        """
    end
  end
end
