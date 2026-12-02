# frozen_string_literal: true

require_relative "test_helper"
require "yenilik/katalog"

class KatalogTest < Minitest::Test
  def test_her_problem_icin_celiskiler_bos_degil_ve_other_icerir
    Katalog::PROBLEMLER.each_key do |problem|
      celiskiler = Katalog.celiskiler_icin(problem)
      refute_empty celiskiler
      assert_includes celiskiler, :other
      assert celiskiler.all? { |anahtar| Katalog::CELISKILER.key?(anahtar) }
    end
  end

  def test_cozumler_icin_tanimli_cift_beklenen_listeyi_dondurur
    cozumler = Katalog.cozumler_icin(:yavaslik, :bellek_artisi)
    assert_equal %i[asenkron_kuyruk paralellestirme parcalama other], cozumler
  end

  def test_matristeki_her_cozum_anahtari_cozumler_kumesinde_tanimli
    Katalog::CELISKI_MATRISI.each do |(problem, celiski), cozumler|
      assert Katalog::PROBLEMLER.key?(problem), "Tanımsız problem: #{problem}"
      assert Katalog::CELISKILER.key?(celiski), "Tanımsız çelişki: #{celiski}"
      cozumler.each do |cozum|
        assert Katalog::COZUMLER.key?(cozum), "Tanımsız çözüm: #{cozum}"
      end
    end
  end

  def test_tanimsiz_cift_genel_listeye_duser
    cozumler = Katalog.cozumler_icin(:other, :other)
    assert_equal Katalog::GENEL_COZUMLER + [:other], cozumler
  end

  def test_criteria_cikti_anahtarlari_string
    sonuc = Katalog.criteria(Katalog::PROBLEMLER, %i[yavaslik other])
    assert_equal %w[yavaslik other], sonuc.keys
    assert sonuc.keys.all? { |anahtar| anahtar.is_a?(String) }
  end

  def test_etiket_doner
    assert_equal "Performans / yavaşlık", Katalog.etiket(Katalog::PROBLEMLER, :yavaslik)
  end
end
