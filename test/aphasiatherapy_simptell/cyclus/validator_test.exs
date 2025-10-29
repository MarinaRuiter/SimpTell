defmodule AphasiatherapySimptell.ValidatorTest do
  @moduledoc false
  use ExUnit.Case

  alias Aphasiatherapy.Simptell.Word
  alias AphasiatherapySimptell.Validator

  describe "check_order/1" do
    test "valid sentence: subject-verb" do
      words = [
        %Word{constituent: "subject"},
        %Word{constituent: "verb"}
      ]

      assert Validator.check_order(words) == :valid
    end

    test "valid sentence: subject-verb-dir_object" do
      words = [
        %Word{constituent: "subject"},
        %Word{constituent: "dir_object"},
        %Word{constituent: "verb"}
      ]

      assert Validator.check_order(words) == :valid
    end

    test "valid sentence: subject-verb-dir_object-pp_adjunct" do
      words = [
        %Word{constituent: "subject"},
        %Word{constituent: "dir_object"},
        %Word{constituent: "pp_adjunct"},
        %Word{constituent: "verb"}
      ]

      assert Validator.check_order(words) == :valid
    end

    test "invalid sentence: dir_object before subject" do
      words = [
        %Word{constituent: "dir_object"},
        %Word{constituent: "verb"},
        %Word{constituent: "subject"}
      ]

      assert Validator.check_order(words) ==
               {:invalid, "dir_object", "Cannot come before a subject"}
    end

    test "invalid sentence: never start with a verb" do
      words = [
        %Word{constituent: "verb"}
      ]

      assert Validator.check_order(words) == {:invalid, "verb", "Cannot be the start"}
    end

    test "invalid sentence: direct object before subject" do
      words = [
        %Word{constituent: "dir_object"},
        %Word{constituent: "subject"}
      ]

      assert Validator.check_order(words) ==
               {:invalid, "dir_object", "Cannot come before a subject"}
    end

    test "invalid sentence: prepositional object before subject" do
      words = [
        %Word{constituent: "pp_object"},
        %Word{constituent: "subject"}
      ]

      assert Validator.check_order(words) ==
               {:invalid, "pp_object", "Cannot come before a subject"}
    end

    test "invalid sentence: subject after verb" do
      words = [
        %Word{constituent: "subject"},
        %Word{constituent: "verb"},
        %Word{constituent: "subject"}
      ]

      # subject cannot come after a verb will not be shown as the verb will already catch this error
      assert Validator.check_order(words) == {:invalid, "verb", "Cannot come before a subject"}
    end

    test "invalid sentence: indirect object after direct object" do
      words = [
        %Word{constituent: "dir_object"},
        %Word{constituent: "indir_object"},
        %Word{constituent: "verb"}
      ]

      assert Validator.check_order(words) ==
               {:invalid, "indir_object", "Cannot come after a dir object"}
    end

    test "invalid sentence: pp_adjunct after pp_object" do
      words = [
        %Word{constituent: "pp_object"},
        %Word{constituent: "pp_adjunct"},
        %Word{constituent: "verb"}
      ]

      assert Validator.check_order(words) ==
               {:invalid, "pp_adjunct", "Cannot come after a pp object"}
    end
  end

  describe "validation testcases" do
    test "all the cases from rules document" do
      [
        %Word{default_text: "Op vriend", constituent: "pp_object"},
        %Word{default_text: "Gewacht", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Gewacht", constituent: "verb"},
        %Word{default_text: "Op vriend", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "In bos", constituent: "pp_adjunct"},
        %Word{default_text: "Gewandeld", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Gewandeld", constituent: "verb"},
        %Word{default_text: "In bos", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Op werk", constituent: "pp_adjunct"},
        %Word{default_text: "Op taart", constituent: "pp_object"},
        %Word{default_text: "Getrakteerd", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Op werk", constituent: "pp_adjunct"},
        %Word{default_text: "Getrakteerd", constituent: "verb"},
        %Word{default_text: "Op taart", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Op taart", constituent: "pp_object"},
        %Word{default_text: "Op werk", constituent: "pp_adjunct"},
        %Word{default_text: "Getrakteerd", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Op taart", constituent: "pp_object"},
        %Word{default_text: "Getrakteerd", constituent: "verb"},
        %Word{default_text: "Op werk", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Getrakteerd", constituent: "verb"},
        %Word{default_text: "Op werk", constituent: "pp_adjunct"},
        %Word{default_text: "Op taart", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Getrakteerd", constituent: "verb"},
        %Word{default_text: "Op taart", constituent: "pp_object"},
        %Word{default_text: "Op werk", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Man", constituent: "subject"},
        %Word{default_text: "Verkouden", constituent: "ap_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Verkouden", constituent: "ap_adjunct"},
        %Word{default_text: "Man", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Collega", constituent: "np_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Collega", constituent: "np_adjunct"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Melk", constituent: "subject"},
        %Word{default_text: "Over datum", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Over datum", constituent: "pp_adjunct"},
        %Word{default_text: "Melk", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Man", constituent: "subject"},
        %Word{default_text: "Gestreken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Gestreken", constituent: "verb"},
        %Word{default_text: "Man", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Hans", constituent: "subject"},
        %Word{default_text: "Bagage (dir_object)"},
        %Word{default_text: "Verloren", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Hans", constituent: "subject"},
        %Word{default_text: "Verloren", constituent: "verb"},
        %Word{default_text: "Bagage", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Bagage", constituent: "dir_object"},
        %Word{default_text: "Hans", constituent: "subject"},
        %Word{default_text: "Verloren", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Bagage", constituent: "dir_object"},
        %Word{default_text: "Verloren", constituent: "verb"},
        %Word{default_text: "Hans", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Verloren", constituent: "verb"},
        %Word{default_text: "Hans", constituent: "subject"},
        %Word{default_text: "Bagage", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Verloren", constituent: "verb"},
        %Word{default_text: "Bagage", constituent: "dir_object"},
        %Word{default_text: "Hans", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Met handen", constituent: "pp_adjunct"},
        %Word{default_text: "Eten", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Eten", constituent: "verb"},
        %Word{default_text: "Met handen", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Met handen", constituent: "pp_adjunct"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Eten", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Met handen", constituent: "pp_adjunct"},
        %Word{default_text: "Eten", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Eten", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Met handen", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Eten", constituent: "verb"},
        %Word{default_text: "Met handen", constituent: "pp_adjunct"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Thee", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Oma", constituent: "indir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Thee", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Oma", constituent: "indir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Thee", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Ingeschonken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Thee", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Oma", constituent: "indir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Ingeschonken", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Oma", constituent: "indir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Thee", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Oma", constituent: "indir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Thee", constituent: "dir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Anne", constituent: "subject"},
        %Word{default_text: "Oma", constituent: "indir_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Ingeschonken", constituent: "verb"},
        %Word{default_text: "Thee", constituent: "dir_object"},
        %Word{default_text: "Oma", constituent: "indir_object"},
        %Word{default_text: "Anne", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Meedoen", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn val -> assert val == :valid end)

      [
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Meedoen", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Meedoen", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Meedoen", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Suzan", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Suzan", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Meedoen", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Meedoen", constituent: "verb"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Suzan", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Suzan", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Suzan", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"},
        %Word{default_text: "Suzan", constituent: "subject"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)

      [
        %Word{default_text: "Meedoen", constituent: "verb"},
        %Word{default_text: "Al jaren", constituent: "pp_adjunct"},
        %Word{default_text: "Suzan", constituent: "subject"},
        %Word{default_text: "Aan PC-loterij", constituent: "pp_object"}
      ]
      |> Validator.check_order()
      |> then(fn {val, _contituent, _message} -> assert val == :invalid end)
    end
  end
end
