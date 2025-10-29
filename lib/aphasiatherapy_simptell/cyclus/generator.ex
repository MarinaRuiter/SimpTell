defmodule AphasiatherapySimptell.Generator do
  @moduledoc """
  This module is responsible for generating a so called CYCLUS. It checks if a #{Client} has a "open" #{ClientCyclus} and does one of 2 things:

  The Client HAS NO "open" Cyclus, a new Cylcus is returned based on the current :level of the Client.
  - Sentences are fetched by the given level
  - Sentence & word order is randomized

  The Client HAS A "open" Cyclus this cyclus is returned
  - Sentences are fetched by the given level
  - Sentence & word order is randomized
  - All previously answered items are filtered, marked as answered and moved to the front of the list
  """
  alias Aphasiatherapy.Accounts.Client
  alias Aphasiatherapy.Simptell.{ClientCycluses, Sentences}

  @doc """
  Returns a series of Sentences for a client to make based on the clients active Simptell level.
  It checks if any unfinished cycluses are present.
  If so, it will filter all previously completed sentences.
  """
  def cyclus(%Client{simptell_level: nil}), do: {:error, :simptell_not_active_for_client}

  def cyclus(%Client{simptell_level: level, id: client_id}) do
    ClientCycluses.get_active_client_cyclus(client_id)
    |> case do
      nil ->
        %{client_id: client_id, level: level, iteration: 1}
        |> ClientCycluses.insert_client_cyclus()
        |> then(fn {:ok, cyclus} ->
          cyclus
          |> Map.put(:sentences, level |> Sentences.list() |> Enum.shuffle())
          |> Map.put(:answers, [])
        end)

      uncompleted_cyclus ->
        level
        |> Sentences.list()
        |> Enum.shuffle()
        |> map_answers(uncompleted_cyclus.answers)
        |> then(&Map.put(uncompleted_cyclus, :sentences, &1))
    end
  end

  defp map_answers(sentences, answers) do
    sentences
    |> Enum.map(fn sentence ->
      Map.put(sentence, :answer, Enum.find(answers, fn a -> a.sentence_id == sentence.id end))
    end)
    |> Enum.sort_by(&sort_key_for_sentence/1)
  end

  # unanswered
  defp sort_key_for_sentence(%{answer: nil}), do: 2
  # partially answered
  defp sort_key_for_sentence(%{answer: %{correct_word_form: nil}}), do: 1
  # fully answered
  defp sort_key_for_sentence(_), do: 0
end
