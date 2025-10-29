defmodule AphasiatherapySimptell.CyclusLive do
  use AphasiatherapySimptell, :live_view

  alias Aphasiatherapy.GcpStorageHelper
  alias Aphasiatherapy.Simptell.{ClientCyclus, ClientCycluses, ClientCyclusAnswers, Sentence}

  import AphasiatherapySimptellWeb.Components.HelpDialog

  @new_sentence_state %{step: "intro", progress: "start"}

  def exercise_title("intro"), do: "Intro"
  def exercise_title("order"), do: "Volgorde kiezen"
  def exercise_title("word_form"), do: "Woordvorm kiezen"

  defp next_level_icon(_, _, _, true), do: "👍"

  defp next_level_icon(%{level: c_level}, new_level, score, _) when new_level > c_level,
    do: "👍"

  defp next_level_icon(%{level: c_level}, new_level, score, _) when new_level < c_level,
    do: "👎"

  defp next_level_icon(_, _, _, _), do: ""

  defp next_level_message(_, _, _, true),
    do:
      "Dit was de laatste oefening van SimpTell. U heeft alle 19 niveaus gedaan! We zetten niveau 3 weer voor u klaar. Zo kunt u eventueel nog doorgaan met oefenen"

  defp next_level_message(%{level: c_level}, new_level, score, _) when new_level > c_level,
    do:
      ~s(Uw score was #{round(score)} %. We maken het iets moeilijker. U krijgt oefeningen van het volgende niveau.)

  defp next_level_message(%{level: c_level}, new_level, score, _) when new_level == c_level,
    do: ~s(Uw score was #{round(score)} %. U blijft nog even oefenen op het huidige niveau.)

  defp next_level_message(%{level: c_level}, new_level, score, _) when new_level < c_level,
    do:
      ~s(Uw score was #{round(score)} %. We maken het iets makkelijker. U krijgt weer oefeningen van het vorige niveau.)

  defp next_level_button(%{level: c_level}, new_level) when new_level > c_level,
    do: "Volgend niveau"

  defp next_level_button(_, _),
    do: "Volgende sessie"

  defp helper_audio("intro"), do: GcpStorageHelper.create_signed_get(~s(assets/help/intro.mp3))

  defp helper_audio("order"), do: GcpStorageHelper.create_signed_get(~s(assets/help/cards.mp3))

  defp helper_audio("word_form"),
    do: GcpStorageHelper.create_signed_get(~s(assets/help/wordchoice.mp3))

  def mount(params, session, socket) do
    {:ok, resource, _} =
      Aphasiatherapy.Guardian.resource_from_token(session["guardian_client_token"])

    client_cyclus = AphasiatherapySimptell.Generator.cyclus(resource)

    case Enum.find(client_cyclus.sentences, fn s ->
           Map.get(s, :answer) && s.answer.correct_word_form == nil
         end) do
      active_sentence = %Sentence{} ->
        answer =
          client_cyclus.answers |> Enum.find(fn a -> a.sentence_id == active_sentence.id end)

        {:ok,
         socket
         |> assign(:cyclus, client_cyclus)
         |> assign(:sentence, active_sentence)
         |> assign(:answer, answer)
         |> assign(:state, %{step: "word_form", progress: "start"})
         |> assign(:ordered_words, get_ordered_words(active_sentence.words, answer))
         |> assign(
           :word_images,
           get_word_images(active_sentence.words, client_cyclus.level, active_sentence.photo_id)
         )
         |> assign(:adeptivity_rule_mistakes, [])
         |> assign(:debug_mode, params["debug"])}

      nil ->
        {:ok,
         socket
         |> assign(
           :cyclus,
           client_cyclus |> Map.put(:sentences, client_cyclus.sentences)
         )
         |> assign(
           :sentence,
           Enum.find(client_cyclus.sentences, fn s ->
             Enum.all?(client_cyclus.answers, fn a -> a.sentence_id != s.id end)
           end)
         )
         |> assign(:state, @new_sentence_state)
         |> then(
           &assign(
             &1,
             :word_images,
             get_word_images(
               &1.assigns.sentence.words,
               client_cyclus.level,
               &1.assigns.sentence.photo_id
             )
           )
         )
         |> assign(:answer, nil)
         |> assign(:adeptivity_rule_mistakes, [])
         |> assign(:debug_mode, params["debug"])}
    end
  end

  def handle_event("go_to_word_order", _params, socket) do
    {:noreply,
     socket
     |> assign(:state, %{step: "order", progress: "in_progress"})}
  end

  def handle_event("go_to_word_forms", _params, socket) do
    {:noreply,
     socket
     |> assign(:state, %{step: "word_form", progress: "in_progress"})}
  end

  def handle_event("go_to_next_sentence", _params, socket) do
    new_sentence =
      socket.assigns.cyclus.sentences
      |> Enum.find_index(fn sentence -> sentence.id == socket.assigns.sentence.id end)
      |> then(fn index -> Enum.at(socket.assigns.cyclus.sentences, index + 1) end)

    {:noreply,
     socket
     |> assign(:sentence, new_sentence)
     |> assign(
       :word_images,
       get_word_images(new_sentence.words, socket.assigns.cyclus.level, new_sentence.photo_id)
     )
     |> assign(:state, @new_sentence_state)
     |> assign(:answer, nil)}
  end

  # ExerciseOrder state is set when new words come in. Passing words again will reset the state.
  # ExerciseWordForm takes a unused value as there is no clear reset value
  def handle_event("retry", _params, socket) do
    if socket.assigns.state.step == "order" do
      update_order_excercise(words: socket.assigns.sentence.words)
    else
      update_word_form_excercise(retry: true)
    end

    {:noreply, socket |> assign(:state, Map.put(socket.assigns.state, :progress, "in_progress"))}
  end

  #############################
  # HANDLE WORDORDER EXERCISE #
  #############################

  # when validating, on success we set an extra assign ":ordered_words" that persists the users
  # chosen word order for the next step
  # If an answer cannot be stored we show an error and we don't change the progress
  def handle_info({:word_order_validated, selected_words, correct, constituent}, socket) do
    chosen = chosen_sentence(selected_words)

    case upsert_answer(socket.assigns, correct, chosen) do
      {:ok, answer} ->
        new_state =
          if correct == "invalid" && constituent == "verb" do
            socket.assigns.state
          else
            Map.put(socket.assigns.state, :progress, correct)
          end

        {:noreply,
         socket
         |> assign(:answer, answer)
         |> assign(:ordered_words, selected_words)
         |> assign(:state, new_state)}

      {:error, _changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, "Antwoord kon niet worden opgeslagen")}
    end
  end

  defp upsert_answer(%{answer: nil} = assigns, correct, chosen) do
    insert_answer(
      assigns,
      %{correct_word_order: correct == "valid", chosen_order: chosen}
    )
  end

  defp upsert_answer(%{answer: answer}, correct, chosen) do
    {:ok, Map.put(answer, :ordered_words, chosen)}
  end

  ############################
  # HANDLE WORDFORM EXERCISE #
  ############################

  # Can take the following results from ExerciseWordForm
  # {:word_form_answer, :success, new_correct_answers}
  # -> word succesfull, save any fields that might be missing
  # {:word_form_answer, :failed, :verb, selected_word_form.text}
  # -> store the incorrect chose form
  # {:word_form_finished, new_correct_answers}
  # -> audio was finished, update state
  def handle_info({:word_form_answer, :success, input}, socket) do
    IO.inspect(input, label: "INPUT")
    arguments = word_form_valid_arguments(socket.assigns, input)

    case ClientCyclusAnswers.update_client_cyclus_answer(socket.assigns.answer, arguments) do
      {:ok, answer} ->
        {:noreply,
         socket
         |> assign(
           :adeptivity_rule_mistakes,
           store_adeptivity_mistakes(socket.assigns.adeptivity_rule_mistakes, input.mistakes)
         )
         #  |> assign(
         #    :adeptivity_rules,
         #    new_adeptivity_rules(socket.assigns.adeptivity_rules, type)
         #  )
         |> assign(:answer, answer)}

      {:error, _res} ->
        {:noreply, put_flash(socket, :error, "Antwoord kon niet worden opgeslagen")}
    end
  end

  def handle_info({:word_form_answer, :failed, :verb, text}, socket) do
    case ClientCyclusAnswers.update_client_cyclus_answer(socket.assigns.answer, %{
           chosen_form: text,
           correct_word_form: false
         }) do
      {:ok, answer} ->
        {:noreply,
         socket
         |> assign(:state, %{step: "word_form", progress: "invalid"})
         |> assign(:answer, answer)}

      {:error, _res} ->
        {:noreply, put_flash(socket, :error, "Antwoord kon niet worden opgeslagen")}
    end
  end

  def handle_info({:word_form_finished, new_correct_answers}, socket) do
    {:noreply,
     socket
     |> maybe_set_adeptivity_rules()
     |> assign(:state, %{step: "word_form", progress: "audio"})
     |> assign(
       :target_sentence,
       target_sentence(new_correct_answers, socket.assigns.ordered_words)
     )}
  end

  #########################
  # HANDLE AUDIO EXERCISE #
  ##########################

  def handle_info(:audio_done, socket) do
    handle_info({:audio_finished, nil}, socket)
  end

  def handle_info({:audio_done, audio_binary}, socket) do
    audio_path =
      case GcpStorageHelper.upload_file(audio_name(socket), audio_binary,
             content_type: "audio/webm"
           ) do
        {:ok, %{"name" => name}} ->
          name

        err ->
          nil
      end

    handle_info({:audio_finished, audio_path}, socket)
  end

  def handle_info({:audio_finished, audio_path}, socket) do
    index =
      socket.assigns.cyclus.sentences
      |> Enum.find_index(fn sentence -> sentence.id == socket.assigns.sentence.id end)

    new_sentence =
      Enum.at(socket.assigns.cyclus.sentences, index + 1)

    cond do
      is_nil(new_sentence) && index + 1 == Enum.count(socket.assigns.cyclus.sentences) ->
        with _ <-
               ClientCyclusAnswers.update_client_cyclus_answer(socket.assigns.answer, %{
                 audio_file: audio_path
               }),
             {:ok, updated_cyclus, level, score, reset} <-
               ClientCycluses.get_by(id: socket.assigns.cyclus.id)
               |> ClientCycluses.finish_client_cyclus() do
          {:noreply,
           socket
           |> assign(:state, %{step: "word_form", progress: "cyclus_completed"})
           |> assign(:next_level, level)
           |> assign(:reset, reset)
           |> assign(:score, score)}
        else
          {:error, _res} ->
            {:noreply,
             put_flash(socket, :error, "Sessie of nieuw level kon niet worden opgeslagen")}
        end

      true ->
        case ClientCyclusAnswers.update_client_cyclus_answer(socket.assigns.answer, %{
               audio_file: audio_path
             }) do
          {:ok, answer} ->
            {:noreply, socket |> assign(:state, %{step: "word_form", progress: "completed"})}

          {:error, _res} ->
            {:noreply,
             socket
             |> put_flash(:error, "Audio kon niet worden opgeslagen")
             |> assign(:state, %{step: "word_form", progress: "completed"})}
        end
    end
  end

  ###########
  # HELPERS #
  ###########

  # Updates that are send back to the ExerciseOrder comonent
  defp update_order_excercise(args) do
    send_update(
      AphasiatherapySimptellWeb.Cyclus.ExcerciseOrder,
      [id: "exercise-order"] ++ args
    )
  end

  # Updates that are send back to the ExerciseOrder comonent
  defp update_word_form_excercise(args) do
    send_update(
      AphasiatherapySimptellWeb.Cyclus.ExcerciseWordForm,
      [id: "exercise-word-form"] ++ args
    )
  end

  defp insert_answer(assigns, arguments \\ [])

  defp insert_answer(%{answer: answer}, _arguments) when not is_nil(answer), do: {:ok, answer}

  defp insert_answer(assigns, arguments) do
    base_answer = %{
      sentence_id: assigns.sentence.id,
      client_cyclus_id: assigns.cyclus.id,
      adeptivity_article: assigns.cyclus.adeptivity_article,
      adeptivity_preposition: assigns.cyclus.adeptivity_preposition
    }

    arguments
    |> Enum.reduce(assigns.answer || base_answer, fn {key, val}, acc ->
      Map.put(acc, key, val)
    end)
    |> ClientCyclusAnswers.insert_client_cyclus_answer()
  end

  defp word_form_valid_arguments(assigns, input) do
    %{}
    |> then(fn x ->
      if assigns.answer.chosen_form == nil do
        x
        |> Map.put(
          :chosen_form,
          get_chosen_form(assigns.sentence.words, input.new_correct_answers)
        )
        |> Map.put(:correct_word_form, true)
      else
        x
      end
    end)
    |> then(fn x ->
      cond do
        Enum.all?(input.mistakes, fn w -> w.has_preposition == false end) &&
          !assigns.answer.adeptivity_preposition &&
            Enum.any?(input.new_correct_answers, fn {_, w} -> w.has_preposition end) ->
          Map.put(x, :correct_preposition, true)

        Enum.any?(input.mistakes, fn w -> w.has_preposition end) &&
            !assigns.answer.adeptivity_preposition ->
          Map.put(x, :correct_preposition, false)

        true ->
          x
      end
    end)
    |> then(fn x ->
      cond do
        Enum.all?(input.mistakes, fn w -> w.has_article == false end) &&
          !assigns.answer.adeptivity_article &&
            Enum.any?(input.new_correct_answers, fn {_, w} -> w.has_article end) ->
          Map.put(x, :correct_article, true)

        Enum.any?(input.mistakes, fn w -> w.has_article end) &&
            !assigns.answer.adeptivity_article ->
          Map.put(x, :correct_article, false)

        true ->
          x
      end
    end)
  end

  defp chosen_sentence(words),
    do: words |> Enum.map(fn w -> w.default_text end) |> Enum.join(", ")

  defp target_sentence(word_forms, ordered_words) do
    ordered_words
    |> Enum.map(fn word ->
      Enum.find(word_forms, fn {w_id, _wf} ->
        w_id == word.id
      end)
    end)
    |> Enum.map(fn {_word_id, wf} -> wf.text end)
    |> Enum.join(" ")
  end

  defp get_chosen_form(words, word_forms) do
    words
    |> Enum.find(fn w -> w.constituent == "verb" end)
    |> then(fn
      nil -> nil
      found_word -> Enum.find(word_forms, fn {wid, wf} -> wid == found_word.id end)
    end)
    |> case do
      nil -> nil
      {_wid, wf} -> wf.text
    end
  end

  defp get_word_images(words, level, sentence_photo_id) do
    Enum.map(words, fn w ->
      nfd_text = String.normalize(w.default_text, :nfd)

      {w.id,
       GcpStorageHelper.create_signed_get(
         ~s(assets/word/#{level}/#{sentence_photo_id}_#{nfd_text}.jpg)
       )}
    end)
  end

  # This check is done after a wordform exercise and will set the adeptivity rules if need
  def maybe_set_adeptivity_rules(
        %{assigns: %{cyclus: cyclus, adeptivity_rule_mistakes: adeptivity_rule_mistakes}} = socket
      ) do
    args =
      %{}
      |> then(fn args ->
        if count_mistakes(adeptivity_rule_mistakes, :has_article) >= 7 &&
             cyclus.adeptivity_article == false,
           do: Map.put(args, :adeptivity_article, true),
           else: args
      end)
      |> then(fn args ->
        if count_mistakes(adeptivity_rule_mistakes, :has_preposition) >= 3 &&
             cyclus.adeptivity_preposition == false,
           do: Map.put(args, :adeptivity_preposition, true),
           else: args
      end)

    with false <- Enum.empty?(args),
         target = %ClientCyclus{} <- ClientCycluses.get_by(id: cyclus.id),
         {:ok, new_cyclus} <- ClientCycluses.update_client_cyclus(target, args) do
      socket
      |> assign(
        :cyclus,
        cyclus
        |> Map.put(:adeptivity_preposition, new_cyclus.adeptivity_preposition)
        |> Map.put(:adeptivity_article, new_cyclus.adeptivity_article)
      )
    else
      true ->
        socket

      {:error, _res} ->
        socket |> put_flash(:error, "Antwoord kon niet worden opgeslagen")
    end
  end

  # keeps a list of lists. Each lists contains all mistakes from that sentence. When the list gets to 10 sentences, we remove the first one
  defp store_adeptivity_mistakes(existing_mistakes, new_mistakes)
       when length(existing_mistakes) > 9 do
    existing_mistakes
    |> Enum.slice(1..9)
    |> store_adeptivity_mistakes(new_mistakes)
  end

  defp store_adeptivity_mistakes(existing_mistakes, new_mistakes) do
    existing_mistakes ++ [new_mistakes]
  end

  defp get_ordered_words(words, answer) do
    chosen =
      answer.chosen_order
      |> String.split(",")
      |> Enum.map(&String.trim/1)

    words_by_text =
      words
      |> Enum.into(%{}, fn word -> {word.default_text, word} end)

    Enum.map(chosen, fn text ->
      Map.get(words_by_text, text)
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp audio_name(%{assigns: %{cyclus: cyclus, sentence: sentence}}) do
    ~s(#{cyclus.client_id}_#{cyclus.id}_#{sentence.id}.webm)
  end

  defp count_mistakes(mistakes, key),
    do: mistakes |> Enum.concat() |> Enum.filter(fn w -> Map.get(w, key) end) |> Enum.count()
end
