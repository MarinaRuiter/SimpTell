defmodule AphasiatherapySimptell.Validator do
  @moduledoc """
  This module is responsible for validating the grammatical structure of a sentence
  based on predefined syntactic rules. It ensures that words appear in the correct
  order by checking their position relative to other words in the sentence.

  The validation process follows a set of predefined constraints for different word types.
  For example, a subject cannot come after a verb, and a direct object cannot appear
  before a subject.
  """
  alias Aphasiatherapy.Simptell.Word

  @rules %{
    "subject" => ["notAfterV"],
    "dir_object" => ["notAfterV", "notBeforeS"],
    "indir_object" => ["notAfterDirObj", "notAfterV", "notBeforeS"],
    "pp_adjunct" => ["notAfterV", "notBeforeS", "notAfterPpObj"],
    "pp_object" => ["notAfterV", "notBeforeS"],
    "advp_adjunct" => ["notAfterV", "notBeforeS"],
    "ap_adjunct" => ["notAfterV", "notBeforeS"],
    "np_adjunct" => ["notAfterV", "notBeforeS"],
    "verb" => ["notBeforeS"]
  }

  @doc """
  Validates the order of words in a sentence according to predefined grammatical rules.

  ## How it works
  - Iterates through the list of words, checking each word against its position constraints.
  - If all words follow the rules, returns `:valid`.
  - If a rule is violated, returns `{:invalid, reason}`.
  - If an unexpected error occurs, returns `{:error, reason}`.

  ## Examples

      iex> words = [%Word{constituent: "subject"}, %Word{constituent: "verb"}]
      iex> AphasiatherapySimptell.Validator.check_order(words)
      :valid
  """
  @spec check_order([Word.t()]) :: :valid | {:invalid, String.t()} | {:error, any()}
  def check_order(words) do
    words
    |> Enum.with_index()
    |> Enum.reduce_while(:valid, fn {word, index}, acc ->
      case check_position(words, word, index) do
        :valid -> {:cont, acc}
        {:invalid, constituent, reason} -> {:halt, {:invalid, constituent, reason}}
        reason -> {:halt, {:error, reason}}
      end
    end)
  end

  @doc """
  Checks if a word's position in the sentence follows the grammatical rules.

  ## How it works
  - Retrieves the rules for the given word type.
  - Evaluates conditions to determine if the word is misplaced.
  - Returns `:valid` if the word is correctly placed, otherwise returns `{:invalid, reason}`.

  ## Parameters
  - `words`: The full list of words in the sentence.
  - `word`: The specific word to check.
  - `index`: The index of the word in the sentence.

  ## Examples

      iex> words = [%Word{constituent: "verb"}, %Word{constituent: "subject"}]
      iex> AphasiatherapySimptell.Validator.check_position(words, %Word{constituent: "verb"}, 0)
      {:invalid, "verb", "Cannot be the start"}
  """
  @spec check_position([Word.t()], Word.t(), integer()) ::
          :valid | {:invalid, Word.constituent_types(), String.t()}
  defp check_position(words, %Word{constituent: constituent}, index) do
    rules = Map.get(@rules, constituent, [])

    cond do
      constituent == "verb" and index == 0 and Enum.count(words) > 1 ->
        {:invalid, constituent, "Cannot be the start"}

      "notAfterV" in rules and word_comes_after?(words, index, "verb") ->
        {:invalid, constituent, "Cannot come after a verb"}

      "notAfterDirObj" in rules and word_comes_after?(words, index, "dir_object") ->
        {:invalid, constituent, "Cannot come after a dir object"}

      "notAfterPpObj" in rules and word_comes_after?(words, index, "pp_object") ->
        {:invalid, constituent, "Cannot come after a pp object"}

      "notBeforeS" in rules and word_comes_before?(words, index, "subject") ->
        {:invalid, constituent, "Cannot come before a subject"}

      true ->
        :valid
    end
  end

  @doc """
  Checks if a word appears after another specified word type in the sentence.

  ## How it works
  - Takes all words before the given index.
  - Checks if any of those words match the specified `target_constituent`.
  - Returns `true` if a match is found, otherwise `false`.

  ## Parameters
  - `words`: The full list of words in the sentence.
  - `index`: The index of the word to check.
  - `target_constituent`: The word type that should not appear before the given word.

  ## Examples

      iex> words = [%Word{constituent: "verb"}, %Word{constituent: "subject"}]
      iex> AphasiatherapySimptell.Validator.word_comes_after?(words, 1, "verb")
      true
  """
  @spec word_comes_after?([Word.t()], integer(), String.t()) :: boolean()
  defp word_comes_after?(words, index, target_constituent) do
    words
    |> Enum.take(index)
    |> Enum.any?(fn %Word{constituent: c} -> c == target_constituent end)
  end

  @doc """
  Checks if a word appears before another specified word type in the sentence.

  ## How it works
  - Takes all words after the given index.
  - Checks if any of those words match the specified `target_constituent`.
  - Returns `true` if a match is found, otherwise `false`.

  ## Parameters
  - `words`: The full list of words in the sentence.
  - `index`: The index of the word to check.
  - `target_constituent`: The word type that should not appear after the given word.

  ## Examples

      iex> words = [%Word{constituent: "subject"}, %Word{constituent: "verb"}]
      iex> AphasiatherapySimptell.Validator.word_comes_before?(words, 0, "verb")
      true
  """
  @spec word_comes_before?([Word.t()], integer(), String.t()) :: boolean()
  defp word_comes_before?(words, index, target_constituent) do
    words
    |> Enum.drop(index + 1)
    |> Enum.any?(fn %Word{constituent: c} -> c == target_constituent end)
  end
end
