# frozen_string_literal: true

require_relative "test_helper"
require "yenilik/karne"

class KarneTest < Minitest::Test
  def ornek_kararlar
    [
      Karar.new(
        secim: :yavaslik,
        olasiliklar: { yavaslik: 0.90, olceklenebilirlik: 0.10 },
        guven: 0.90,
        uyan_var_mi: 0.95,
        sure_ms: 140
      ),
      Karar.new(
        secim: :bellek_artisi,
        olasiliklar: { bellek_artisi: 0.70, tutarlilik_kaybi: 0.30 },
        guven: 0.70,
        uyan_var_mi: 0.92,
        sure_ms: 155
      ),
      Karar.new(
        secim: :onbellekleme,
        olasiliklar: { onbellekleme: 0.80, paralellestirme: 0.15, parcalama: 0.05 },
        guven: 0.80,
        uyan_var_mi: 0.94,
        sure_ms: 251
      )
    ]
  end

  def test_odev_ornek_satiri_birebir_uretilir
    kararlar = ornek_kararlar
    sonuclar = [
      Puanlama.adim_sonucu(adim: "Problem", kullanici: :yavaslik, karar: kararlar[0]),
      Puanlama.adim_sonucu(adim: "Çelişki", kullanici: :bellek_artisi, karar: kararlar[1]),
      Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :paralellestirme, karar: kararlar[2])
    ]

    cikti = Karne.metin(sonuclar, kararlar, saglayici_adi: "Gemini Decision 1", renkli: false)

    assert_includes cikti, "Adım 2 (Problem): Model %90 Performans / yavaşlık dedi"
    assert_includes cikti, "Adım 3a (Çelişki): Model %70 Bellek tüketimi artışı dedi"
    assert_includes cikti, "Adım 3b (Çözüm): Model %80 Önbellekleme dedi (2. güçlü: %15 Paralelleştirme). Sen Paralelleştirme dedin → 2 ceza puanı."
    assert_includes cikti, "2. Problem"
    assert_includes cikti, "3a. Çelişki"
    assert_includes cikti, "3b. Çözüm"
    assert_match(/Adım\s+\|\s+Sen\s+\|\s+Model \(%\)\s+\|\s+2\. güçlü \(%\)/, cikti)
    assert_includes cikti, "Çelişki Avcısı"
    refute_match(/\e\[/, cikti)
  end

  def test_belirsiz_adimda_uyari_satiri_gorunur
    karar = Karar.new(
      secim: :other,
      olasiliklar: { other: 0.62, onbellekleme: 0.38 },
      guven: 0.62,
      uyan_var_mi: 0.40,
      sure_ms: 180
    )
    sonuclar = [Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :onbellekleme, karar:)]

    cikti = Karne.metin(sonuclar, [karar], saglayici_adi: "Gemini Decision 1", renkli: false)

    assert_includes cikti, "⚠ Model seçeneklerin hiçbirinin uymadığını düşünüyor (other/none %62). Bu adım puanlanmadı."
  end

  def test_hiz_notu_ortalama_ve_kat_hesabini_dogru_yapar
    kararlar = ornek_kararlar
    sonuclar = [
      Puanlama.adim_sonucu(adim: "Problem", kullanici: :yavaslik, karar: kararlar[0]),
      Puanlama.adim_sonucu(adim: "Çelişki", kullanici: :bellek_artisi, karar: kararlar[1]),
      Puanlama.adim_sonucu(adim: "Çözüm", kullanici: :onbellekleme, karar: kararlar[2])
    ]

    cikti = Karne.metin(sonuclar, kararlar, saglayici_adi: "Gemini Decision 1", renkli: false)

    assert_includes cikti, "⏱ Karar modeli: ort. 182 ms (en hızlı 140 ms, en yavaş 251 ms) — 3 çağrı"
    assert_includes cikti, "yaklaşık 27 kat hızlıydı"
  end

  def test_renkli_modda_ansi_kodlari_ve_no_color_destegi
    assert Renk.yesil("ok", aktif: true).start_with?("\e[32m")
    assert_equal "ok", Renk.yesil("ok", aktif: false)

    fake_tty = Struct.new(:tty).new(true)
    def fake_tty.tty? = tty
    refute Renk.renkli?(fake_tty, env: { "NO_COLOR" => "1" })
    assert Renk.renkli?(fake_tty, env: {})
  end
end
