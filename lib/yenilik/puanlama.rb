# frozen_string_literal: true

require_relative "karar"

AdimSonucu = Data.define(
  :adim,
  :kullanici,
  :model_secim,
  :model_p,
  :ikinci,
  :ikinci_p,
  :puan,
  :ceza,
  :uyari
)

module Puanlama
  module_function

  NOUL_ESIK = 0.5
  GUVEN_ESIK = 0.4

  def adim_sonucu(kullanici:, karar:, adim: "")
    sirali = karar.siralama
    model_secim, model_p = sirali.fetch(0)
    ikinci, ikinci_p = sirali[1] || [nil, 0.0]

    if karar.belirsiz?(noul_esik: NOUL_ESIK, guven_esik: GUVEN_ESIK)
      belirsiz_sonuc(adim:, kullanici:, karar:, model_secim:, model_p:, ikinci:, ikinci_p:)
    else
      puan, ceza = hesapla_puan_ve_ceza(sirali:, kullanici:, karar:)
      AdimSonucu.new(
        adim:,
        kullanici:,
        model_secim:,
        model_p:,
        ikinci:,
        ikinci_p:,
        puan:,
        ceza:,
        uyari: nil
      )
    end
  end

  def rozet(toplam_ceza, _toplam_puan = 0)
    case toplam_ceza
    when 0
      "TRIZ Ustası"
    when 1..4
      "Çelişki Avcısı"
    else
      "Çırak Mühendis"
    end
  end

  def belirsiz_sonuc(adim:, kullanici:, karar:, model_secim:, model_p:, ikinci:, ikinci_p:)
    other_p = karar.olasiliklar.fetch(:other, 1.0 - karar.uyan_var_mi)
    uyari = "⚠ Model seçeneklerin hiçbirinin uymadığını düşünüyor (other/none %#{(other_p * 100).round}). Bu adım puanlanmadı."
    puan = kullanici == :other ? 3 : 0

    AdimSonucu.new(
      adim:,
      kullanici:,
      model_secim:,
      model_p:,
      ikinci:,
      ikinci_p:,
      puan:,
      ceza: 0,
      uyari:
    )
  end
  private_class_method :belirsiz_sonuc

  def hesapla_puan_ve_ceza(sirali:, kullanici:, karar:)
    sira = sirali.index { |(anahtar, _p)| anahtar == kullanici }
    case sira
    when 0
      [(karar.olasiliklar.fetch(kullanici) * 10).round, 0]
    when 1
      [0, 2]
    else
      [0, 4]
    end
  end
  private_class_method :hesapla_puan_ve_ceza
end
