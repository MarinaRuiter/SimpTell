defmodule AphasiatherapySimptell.GeneratorTest do
  @moduledoc false
  use ExUnit.Case

  alias Aphasiatherapy.Accounts
  alias Aphasiatherapy.Simptell.{ClientCycluses, ClientCyclusAnswers, Sentences}
  alias AphasiatherapySimptell.Generator

  describe "cyclus/1" do
    setup do
      random_username = s = for _ <- 1..10, into: "", do: <<Enum.random(~c"0123456789abcdef")>>

      {:ok, client} =
        Accounts.create_client(
          %{
            "client_number" => "some client_number",
            "deleted_at" => ~N[2010-04-17 14:00:00.000000],
            "email" => ~s(#{random_username}@domain.tld),
            "encrypted_password" => "some encrypted_password",
            "first_name" => "some first_name",
            "infix" => "some infix",
            "last_name" => "some last_name",
            "prefix" => "some prefix",
            "status" => "active",
            "username" => random_username,
            "voice_gender" => "female",
            "voice_language" => "flemish",
            "access_code" => "12345"
          },
          []
        )

      [
        client: client
      ]
    end

    test "client has no simptell_level", %{client: client} do
      assert Generator.cyclus(client) == {:error, :simptell_not_active_for_client}
    end

    test "client has no cyclusus", %{client: client} do
      {:ok, simptell_client} = set_simptell(client)
      cyclus = Generator.cyclus(simptell_client)

      assert Enum.count(cyclus.sentences) ==
               Sentences.list(simptell_client.simptell_level) |> Enum.count()
    end

    test "client has no ACTIVE cyclusus", %{client: client} do
      {:ok, simptell_client} = set_simptell(client, 4)

      ClientCycluses.insert_client_cyclus(%{
        level: 3,
        completed_at: DateTime.utc_now(),
        client_id: simptell_client.id
      })

      cyclus = Generator.cyclus(simptell_client)

      assert Enum.count(cyclus.sentences) ==
               Sentences.list(simptell_client.simptell_level) |> Enum.count()
    end

    test "client has active cyclus", %{client: client} do
      {:ok, simptell_client} = set_simptell(client, 3)

      {:ok, unfinished_cyclus} =
        ClientCycluses.insert_client_cyclus(%{
          level: 3,
          adeptivity_article: true,
          adeptivity_preposition: true,
          iteration: 1,
          client_id: simptell_client.id
        })

      sentences = Sentences.list(3)

      ClientCyclusAnswers.insert_client_cyclus_answer(%{
        correct: true,
        correct_word_order: true,
        correct_word_form: true,
        correct_article: true,
        correct_preposition: true,
        adeptivity_article: true,
        adeptivity_preposition: true,
        chosen: Enum.at(sentences, 0).text,
        sentence_id: Enum.at(sentences, 0).id,
        client_cyclus_id: unfinished_cyclus.id
      })

      cyclus = Generator.cyclus(simptell_client)

      assert Enum.count(cyclus.sentences) ==
               Sentences.list(simptell_client.simptell_level) |> Enum.count()

      assert cyclus.sentences |> Enum.filter(& &1.answer) |> Enum.count() == 1
      assert cyclus.sentences |> Enum.reject(& &1.answer) |> Enum.count() == 82
    end
  end

  defp set_simptell(client, level \\ 3) do
    Accounts.update_client(client, %{
      "simptell_active" => true,
      "simptell_level" => level,
      "practitioner_id" => Enum.at(client.practitioners, 0).id
    })
  end
end
