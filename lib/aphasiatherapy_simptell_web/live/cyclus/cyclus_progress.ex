defmodule AphasiatherapySimptellWeb.Cyclus.CyclusProgress do
  use Phoenix.Component

  alias Aphasiatherapy.Simptell.Sentence

  attr(:cyclus, :map, required: true)
  attr(:sentence, Sentence, required: true)

  def cyclus_progress(assigns) do
    sentence_count = Enum.count(assigns.cyclus.sentences)

    index =
      Enum.find_index(assigns.cyclus.sentences, fn s -> s.id == assigns.sentence.id end) ||
        sentence_count - 1

    assigns =
      assigns
      |> assign(:sentence_count, sentence_count)
      |> assign(:active, index + 1)
      |> then(&assign(&1, :progress, (&1.active / &1.sentence_count * 100) |> round()))

    ~H"""
    <div class="mt-4">
      <div class="w-full bg-gray-200 rounded-full h-2.5 dark:bg-gray-700">
        <div class="bg-brand-primary-500 h-2.5 rounded-full" style={"width: " <> Integer.to_string(@progress) <> "%"}></div>
      </div>
      <p class="mt-2">Voortgang: <%= @active %> van <%= @sentence_count %>  -  Niveau <%= @cyclus.level %></p>
    </div>
    """
  end
end
