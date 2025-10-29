defmodule AphasiatherapySimptellWeb.Cyclus.DebugMenu do
  @moduledoc """
  Dev only, easy way to keep track of state regarding answers and rules

  Include in CyclusLive template the following way:
  > <.debug_menu
  >   sentence={@sentence.text}
  >   adeptivity_rules={@adeptivity_rules}
  >   answer={@answer}
  > />
  """
  use Phoenix.Component

  alias Aphasiatherapy.Simptell.ClientCyclusAnswer

  attr(:answer, ClientCyclusAnswer)
  attr(:adeptivity_rules, :map)
  attr(:sentence, :string)
  attr(:cyclus, :map)

  def debug_menu(assigns) do
    ~H"""
      <div class="fixed top-16 right-0 pt-2 pb-2 bg-gray-400 border border-gray-500">
        <div class="bg-orange-100 p-2 mb-2">
          <p>Cyclus details</p>

          <p>adeptivity_preposition: <%= @cyclus.adeptivity_preposition %></p>
          <p>adeptivity_article: <%= @cyclus.adeptivity_article %></p>
        </div>

        <div class="bg-purple-100 p-2 mb-2">
          <p>Adeptivity details</p>

          <p>preposition_mistakes: <%= @adeptivity_rule_mistakes |> Enum.concat() |> Enum.filter(fn w -> w.has_preposition end) |> Enum.count() %></p>
          <p>article_mistakes: <%= @adeptivity_rule_mistakes |> Enum.concat() |> Enum.filter(fn w -> w.has_article end) |> Enum.count() %></p>
        </div>

        <div class="bg-blue-100 p-2 mt-2">
          <p>Sentence</p>
          <p><%= @sentence %></p>
        </div>

        <div class="bg-green-100 p-2 mt-2">
          <p>Answer</p>
          <%= case @answer do %>
            <% nil -> %>
              <p>No answer yet</p>

            <% _ -> %>
              <p>chosen_order: <%= inspect(@answer.chosen_order) %></p>
              <p>chosen_form: <%= inspect(@answer.chosen_form) %></p>
              <p>correct_word_order: <%= inspect(@answer.correct_word_order) %></p>
              <p>correct_word_form: <%= inspect(@answer.correct_word_form) %></p>
              <p>correct_preposition: <%= inspect(@answer.correct_preposition) %></p>
              <p>correct_article: <%= inspect(@answer.correct_article) %></p>
              <p>adeptivity_preposition: <%= inspect(@answer.adeptivity_preposition) %></p>
              <p>adeptivity_article: <%= inspect(@answer.adeptivity_article) %></p>
          <% end %>
        </div>

      </div>
    """
  end
end
