# frozen_string_literal: true

require_relative "katalog"
require_relative "puanlama"
require_relative "renk"

module Karne
  module_function

  KUMELER = {
    "Problem" => Katalog::PROBLEMLER,
    "Çelişki" => Katalog::CELISKILER,
    "Çözüm" => Katalog::COZUMLER
  }.freeze

  def metin(sonuclar, kararlar, saglayici_adi: "Karar Modeli", renkli: false)
    satirlar = ["", "=== KARNE ==="]

    sonuclar.each_with_index do |sonuc, indeks|
      satirlar << satir_ozeti(sonuc, adim_no: indeks + 1)
      satirlar << "  #{Renk.sari(sonuc.uyari, aktif: renkli)}" if sonuc.uyari
    end

    toplam_puan = sonuclar.sum(&:puan)
    toplam_ceza = sonuclar.sum(&:ceza)
    toplam_ms = kararlar.sum(&:sure_ms)

    satirlar << ""
    satirlar << "Toplam puan: +#{toplam_puan} | Toplam ceza: #{toplam_ceza} | Rozet: #{Puanlama.rozet(toplam_ceza, toplam_puan)}"
    satirlar << "Model (#{saglayici_adi}) toplam süre: #{toplam_ms} ms (#{kararlar.length} çağrı)"
    satirlar.join("\n")
  end

  def satir_ozeti(sonuc, adim_no:)
    kume = KUMELER.fetch(sonuc.adim)
    model_ad = Katalog.etiket(kume, sonuc.model_secim)
    model_yuzde = (sonuc.model_p * 100).round
    ikinci_ad = sonuc.ikinci ? Katalog.etiket(kume, sonuc.ikinci) : "-"
    ikinci_yuzde = (sonuc.ikinci_p * 100).round
    kullanici_ad = Katalog.etiket(kume, sonuc.kullanici)

    sonuc_metni =
      if sonuc.ceza.positive?
        "#{sonuc.ceza} ceza puanı."
      elsif sonuc.puan.positive?
        "+#{sonuc.puan} puan."
      else
        "puanlanmadı."
      end

    "Adım #{adim_no} (#{sonuc.adim}): Model %#{model_yuzde} #{model_ad} dedi " \
      "(2. güçlü: %#{ikinci_yuzde} #{ikinci_ad}). Sen #{kullanici_ad} dedin → #{sonuc_metni}"
  end
end
