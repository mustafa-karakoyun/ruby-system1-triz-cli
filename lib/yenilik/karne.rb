# frozen_string_literal: true

require_relative "katalog"
require_relative "puanlama"
require_relative "renk"

module Karne
  module_function

  LLM_REFERANS_MS = 5000.0

  KUMELER = {
    "Problem" => Katalog::PROBLEMLER,
    "Çelişki" => Katalog::CELISKILER,
    "Çözüm" => Katalog::COZUMLER
  }.freeze

  ADIM_NUMARALARI = {
    "Problem" => "2",
    "Çelişki" => "3a",
    "Çözüm" => "3b"
  }.freeze

  BASLIKLAR = ["Adım", "Sen", "Model (%)", "2. güçlü (%)", "Puan", "Ceza", "Süre (ms)"].freeze

  def metin(sonuclar, kararlar, saglayici_adi: "Karar Modeli", renkli: false)
    satirlar = ["", Renk.kalin("=== KARNE ===", aktif: renkli)]

    sonuclar.each_with_index do |sonuc, indeks|
      adim_no = ADIM_NUMARALARI.fetch(sonuc.adim, indeks + 1)
      satirlar << satir_ozeti(sonuc, adim_no:, renkli:)
      satirlar << "  #{Renk.sari(sonuc.uyari, aktif: renkli)}" if sonuc.uyari
    end

    satirlar << ""
    satirlar.concat(tablo_satirlari(sonuclar, kararlar, renkli:))

    toplam_puan = sonuclar.sum(&:puan)
    toplam_ceza = sonuclar.sum(&:ceza)
    rozet = Puanlama.rozet(toplam_ceza, toplam_puan)

    satirlar << ""
    satirlar << ozet_satiri(toplam_puan:, toplam_ceza:, rozet:, renkli:)
    satirlar << ""
    satirlar.concat(hiz_notu_satirlari(kararlar, saglayici_adi:, renkli:))

    satirlar.join("\n")
  end

  def satir_ozeti(sonuc, adim_no:, renkli: false)
    kume = KUMELER.fetch(sonuc.adim)
    model_ad = Katalog.etiket(kume, sonuc.model_secim)
    model_yuzde = (sonuc.model_p * 100).round
    ikinci_ad = sonuc.ikinci ? Katalog.etiket(kume, sonuc.ikinci) : "-"
    ikinci_yuzde = (sonuc.ikinci_p * 100).round
    kullanici_ad = Katalog.etiket(kume, sonuc.kullanici)

    sonuc_metni =
      if sonuc.ceza.positive?
        Renk.kirmizi("#{sonuc.ceza} ceza puanı.", aktif: renkli)
      elsif sonuc.puan.positive? && sonuc.uyari
        Renk.yesil("+#{sonuc.puan} puan (doğru uyarı bonusu).", aktif: renkli)
      elsif sonuc.puan.positive?
        Renk.yesil("+#{sonuc.puan} puan.", aktif: renkli)
      else
        Renk.sari("puanlanmadı.", aktif: renkli)
      end

    "Adım #{adim_no} (#{sonuc.adim}): Model %#{model_yuzde} #{model_ad} dedi " \
      "(2. güçlü: %#{ikinci_yuzde} #{ikinci_ad}). Sen #{kullanici_ad} dedin → #{sonuc_metni}"
  end

  def tablo_satirlari(sonuclar, kararlar, renkli: false)
    satir_verileri = sonuclar.each_with_index.map do |sonuc, indeks|
      kume = KUMELER.fetch(sonuc.adim)
      sure_ms = kararlar.fetch(indeks).sure_ms
      model_yuzde = (sonuc.model_p * 100).round
      ikinci_ad = sonuc.ikinci ? Katalog.etiket(kume, sonuc.ikinci) : "-"
      ikinci_yuzde = (sonuc.ikinci_p * 100).round

      [
        "#{ADIM_NUMARALARI.fetch(sonuc.adim, indeks + 1)}. #{sonuc.adim}",
        Katalog.etiket(kume, sonuc.kullanici),
        "#{Katalog.etiket(kume, sonuc.model_secim)} (%#{model_yuzde})",
        "#{ikinci_ad} (%#{ikinci_yuzde})",
        sonuc.puan.positive? ? "+#{sonuc.puan}" : "0",
        sonuc.ceza.to_s,
        sure_ms.to_s
      ]
    end

    tum_satirlar = [BASLIKLAR] + satir_verileri
    genislikler = BASLIKLAR.each_index.map do |sutun|
      tum_satirlar.map { |satir| satir.fetch(sutun).length }.max
    end

    ayirici = genislikler.map { |g| "-" * g }.join("-+-")
    baslik = hizala_satir(BASLIKLAR, genislikler, renk_uygula: nil)
    govde = satir_verileri.each_with_index.map do |satir, indeks|
      sonuc = sonuclar.fetch(indeks)
      hizala_satir(satir, genislikler, renk_uygula: satir_rengi(sonuc, renkli:))
    end

    [Renk.kalin(baslik, aktif: renkli), ayirici] + govde
  end

  def hizala_satir(satir, genislikler, renk_uygula:)
    hizali = satir.each_with_index.map do |hucre, indeks|
      genislik = genislikler.fetch(indeks)
      metin = indeks >= 4 ? hucre.rjust(genislik) : hucre.ljust(genislik)
      renk_uygula && indeks == 4 && metin.strip != "0" ? renk_uygula.call(metin) : metin
    end
    hizali.join(" | ")
  end
  private_class_method :hizala_satir

  def satir_rengi(sonuc, renkli:)
    return nil unless renkli

    if sonuc.ceza.positive?
      ->(metin) { Renk.kirmizi(metin, aktif: true) }
    elsif sonuc.puan.positive?
      ->(metin) { Renk.yesil(metin, aktif: true) }
    elsif sonuc.uyari
      ->(metin) { Renk.sari(metin, aktif: true) }
    end
  end
  private_class_method :satir_rengi

  def ozet_satiri(toplam_puan:, toplam_ceza:, rozet:, renkli:)
    puan_metni = Renk.yesil("+#{toplam_puan}", aktif: renkli)
    ceza_metni = toplam_ceza.positive? ? Renk.kirmizi(toplam_ceza.to_s, aktif: renkli) : toplam_ceza.to_s
    "Toplam puan: #{puan_metni} | Toplam ceza: #{ceza_metni} | Rozet: #{Renk.kalin(rozet, aktif: renkli)}"
  end
  private_class_method :ozet_satiri

  def hiz_notu_satirlari(kararlar, saglayici_adi:, renkli: false)
    return [] if kararlar.empty?

    cagri_sayisi = kararlar.length
    toplam_ms = kararlar.sum(&:sure_ms)
    ortalama_ms = (toplam_ms.to_f / cagri_sayisi).round
    en_hizli = kararlar.min_by(&:sure_ms).sure_ms
    en_yavas = kararlar.max_by(&:sure_ms).sure_ms
    kat_metni = ortalama_ms.positive? ? "yaklaşık #{(LLM_REFERANS_MS / ortalama_ms).round} kat" : "5000+ kat"

    [
      Renk.kalin(
        "⏱ Karar modeli: ort. #{ortalama_ms} ms (en hızlı #{en_hizli} ms, en yavaş #{en_yavas} ms) — #{cagri_sayisi} çağrı",
        aktif: renkli
      ),
      "   Generatif LLM ile kıyas (referans): aynı türden bir karar için LLM'ler saniyeler sürer",
      "   (ders notu: 5–11 sn; TypeSafe'in kendi iş akışı testinde GPT-5.6 Terra 10.1 sn/vaka, Jev 0.4 sn/vaka).",
      "   Bu turda karar modeli (#{saglayici_adi}), 5 sn'lik referans LLM'den #{kat_metni} hızlıydı.",
      "   (Google'ın açıkladığı Gemini Decision 1 uçtan uca gecikmesi: 150–250 ms.)"
    ]
  end
end
