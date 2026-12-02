# frozen_string_literal: true

require_relative "test_helper"
require "yenilik/puanlama"

class PuanlamaTest < Minitest::Test
  def test_birinci_tercih_eslesmesi_puan_verir
    karar = Karar.new(
      secim: :onbellekleme,
      olasiliklar: { onbellekleme: 0.80, paralellestirme: 0.15, parcalama: 0.05 },
      guven: 0.80,
      uyan_var_mi: 0.95,
      sure_ms: 150
    )

    sonuc = Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :onbellekleme, karar: karar)
    assert_equal 8, sonuc.puan
    assert_equal 0, sonuc.ceza
    assert_nil sonuc.uyari
  end

  def test_odev_ornegi_ikinci_tercihte_iki_ceza_puani
    karar = Karar.new(
      secim: :onbellekleme,
      olasiliklar: { onbellekleme: 0.80, paralellestirme: 0.15, parcalama: 0.05 },
      guven: 0.80,
      uyan_var_mi: 0.90,
      sure_ms: 180
    )

    sonuc = Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :paralellestirme, karar: karar)
    assert_equal 0, sonuc.puan
    assert_equal 2, sonuc.ceza
    assert_equal :onbellekleme, sonuc.model_secim
    assert_equal :paralellestirme, sonuc.ikinci
  end

  def test_ucuncu_tercih_dort_ceza_puani
    karar = Karar.new(
      secim: :onbellekleme,
      olasiliklar: { onbellekleme: 0.70, paralellestirme: 0.20, parcalama: 0.10 },
      guven: 0.70,
      uyan_var_mi: 0.85,
      sure_ms: 170
    )

    sonuc = Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :parcalama, karar: karar)
    assert_equal 0, sonuc.puan
    assert_equal 4, sonuc.ceza
  end

  def test_model_other_secince_belirsiz_ve_uyari_dolu
    karar = Karar.new(
      secim: :other,
      olasiliklar: { other: 0.65, onbellekleme: 0.35 },
      guven: 0.65,
      uyan_var_mi: 0.80,
      sure_ms: 160
    )

    sonuc = Puanlama.adim_sonucu(adim: "Problem", kullanici: :onbellekleme, karar: karar)
    assert_equal 0, sonuc.ceza
    assert_equal 0, sonuc.puan
    assert_includes sonuc.uyari, "⚠"
  end

  def test_noul_dusukse_belirsiz_ve_ceza_sifir
    karar = Karar.new(
      secim: :onbellekleme,
      olasiliklar: { onbellekleme: 0.75, paralellestirme: 0.25 },
      guven: 0.75,
      uyan_var_mi: 0.20,
      sure_ms: 190
    )

    sonuc = Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :paralellestirme, karar: karar)
    assert_equal 0, sonuc.ceza
    assert_includes sonuc.uyari, "⚠"
  end

  def test_model_belirsizken_kullanici_other_secerse_bonus
    karar = Karar.new(
      secim: :other,
      olasiliklar: { other: 0.80, yavaslik: 0.20 },
      guven: 0.80,
      uyan_var_mi: 0.30,
      sure_ms: 140
    )

    sonuc = Puanlama.adim_sonucu(adim: "Problem", kullanici: :other, karar: karar)
    assert_equal 3, sonuc.puan
    assert_equal 0, sonuc.ceza
    refute_nil sonuc.uyari
  end

  def test_rozet_sinirlari
    assert_equal "TRIZ Ustası", Puanlama.rozet(0, 20)
    assert_equal "Çelişki Avcısı", Puanlama.rozet(1, 10)
    assert_equal "Çelişki Avcısı", Puanlama.rozet(4, 10)
    assert_equal "Çırak Mühendis", Puanlama.rozet(5, 10)
  end
end
