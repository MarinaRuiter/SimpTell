defmodule AphasiatherapySimptell.SpeechToText do
  @moduledoc """
  Handles transcription of audio using Google Cloud Speech-to-Text,
  and compares result against a target phrase.
  """

  require Logger

  @gcp_stt_url "https://speech.googleapis.com/v1/speech:recognize"

  @spec transcribe_and_match(binary(), String.t()) ::
          {:correct, String.t()} | {:incorrect, String.t()} | {:error, any()}
  def transcribe_and_match(audio_binary, target_phrase) do
    with {:ok, %{token: token}} <- Goth.fetch(Aphasiatherapy.Goth),
         {:ok, response} <- send_to_gcp(audio_binary, token),
         IO.inspect(response),
         {:ok, transcript} <-
           extract_transcript(response) do
      if transcript_match?(transcript, target_phrase) do
        {:correct, transcript}
      else
        {:incorrect, transcript}
      end
    else
      error -> {:error, error}
    end
  end

  defp send_to_gcp(audio_binary, token) do
    base64_audio = Base.encode64(audio_binary)

    body = %{
      config: %{
        encoding: "WEBM_OPUS",
        # change to NL or BE
        languageCode: "nl-NL"
      },
      audio: %{
        content: base64_audio
      }
    }

    headers = [
      {"Authorization", "Bearer #{token}"},
      {"Content-Type", "application/json"}
    ]

    case HTTPoison.post(@gcp_stt_url, Jason.encode!(body), headers) do
      {:ok, %HTTPoison.Response{status_code: 200, body: body}} ->
        {:ok, Jason.decode!(body)}

      {:ok, %HTTPoison.Response{status_code: code, body: body}} ->
        Logger.error("GCP STT error #{code}: #{body}")
        {:error, :gcp_stt_failed}

      {:error, err} ->
        Logger.error("HTTP error: #{inspect(err)}")
        {:error, :http_error}
    end
  end

  defp extract_transcript(%{"results" => [first | _]}) do
    first
    |> get_in(["alternatives", Access.at(0), "transcript"])
    |> case do
      nil -> {:error, :no_transcript}
      text -> {:ok, text}
    end
  end

  defp extract_transcript(_), do: {:error, :no_results}

  # improve how strict this should be
  defp transcript_match?(transcript, target) do
    normalize(transcript) == normalize(target)
  end

  defp normalize(str) do
    str
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9\s]/, "")
    |> String.trim()
  end
end
