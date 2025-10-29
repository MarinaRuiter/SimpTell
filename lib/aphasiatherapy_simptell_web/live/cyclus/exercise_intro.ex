defmodule AphasiatherapySimptellWeb.Cyclus.ExerciseIntro do
  use Phoenix.Component

  alias Aphasiatherapy.GcpStorageHelper
  alias Aphasiatherapy.Simptell.Sentence
  alias AphasiatherapySimptellWeb.AudioPlayer

  attr(:sentence, Sentence, required: true)
  attr(:level, :any, required: true)

  def exercise_intro(assigns) do
    assigns =
      assign(
        assigns,
        :image,
        GcpStorageHelper.create_signed_get(
          ~s(assets/sentence/#{assigns.sentence.photo_id}_sentence.jpg)
        )
      )
      |> assign(
        :intro_audio,
        GcpStorageHelper.create_signed_get(
          ~s(assets/intro/#{assigns.level}/#{assigns.sentence.photo_id}_intro.mp3)
        )
      )

    ~H"""
    <div class="flex gap-5 w-[832px] max-w-full">
      <div class="image-container flex-1 bg-neutral-500 rounded-md">
        <img src={@image} class="rounded-md mx-auto border" />
      </div>
      <div class="right-container flex-1 my-auto">
        <p class="font-bold mb-[40px]"><%= @sentence.intro %></p>
        <.live_component module={AudioPlayer} id={@sentence.photo_id} src={@intro_audio} autoplay={true} />
      </div>
    </div>
    """
  end
end
