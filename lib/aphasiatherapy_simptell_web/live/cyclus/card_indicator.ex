defmodule AphasiatherapySimptellWeb.Cyclus.CardIndicator do
  @moduledoc """
  Indicates any variant for word cards. Used in ExerciseOrder and ExerciseWordForm
  """
  use Phoenix.Component

  attr(:variant, :string, doc: "success | warn | error")

  def card_indicator(assigns) do
    case assigns.variant do
      "error" ->
        ~H"""
          <div class="absolute top-1 left-1 bg-red-500 text-white rounded-full px-2 text-sm">X</div>
        """

      "warn" ->
        ~H"""
          <div class="absolute top-1 left-1 bg-yellow-400 text-white rounded-full px-2 text-sm">!</div>
        """

      "success" ->
        ~H"""
          <div class="absolute top-1 left-1 bg-green-400 text-white rounded-full px-2 text-sm">✓</div>
        """
    end
  end
end
