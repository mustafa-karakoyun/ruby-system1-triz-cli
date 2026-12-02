# frozen_string_literal: true

require_relative "katalog"
require_relative "puanlama"
require_relative "karne"
require_relative "renk"

class Oyun
  MAX_BOS_NIYET = 3

  def initialize(istemci:, girdi: $stdin, cikti: $stdout)
    @istemci = istemci
    @girdi = girdi
    @cikti = cikti
    @renkli = Renk.renkli?(cikti)
  end

  def calistir
    yaz(Renk.kalin("Yazılım Mühendisliği için Yenilik Algoritması", aktif: @renkli))
    yaz("Karar modeli: #{@istemci.saglayici_adi}")

    toplam_puan = 0
    toplam_ceza = 0
    tur_sayisi = 0

    loop do
      tur_sonucu = bir_tur_oyna(tur_sayisi + 1)
      break unless tur_sonucu

      tur_sayisi += 1
      toplam_puan += tur_sonucu.sum(&:puan)
      toplam_ceza += tur_sonucu.sum(&:ceza)

      break unless yeni_tur_mu?
    end

    return if tur_sayisi.zero?

    yaz("")
    yaz(Renk.kalin("=== GENEL SONUÇ (#{tur_sayisi} tur) ===", aktif: @renkli))
    yaz("Genel Puan: +#{toplam_puan} | Genel Ceza: #{toplam_ceza} | Rozet: #{Puanlama.rozet(toplam_ceza, toplam_puan)}")
  end

  private

  def bir_tur_oyna(tur_no)
    yaz("")
    yaz(Renk.kalin("--- Tur #{tur_no} ---", aktif: @renkli))
    niyet = niyet_al
    return nil unless niyet

    problem, problem_karar = adim_karar_ver(
      baslik: "Adım 2 — Problem seçimi",
      soru: "Bu niyet en çok hangi yazılım mühendisliği problemine karşılık gelir?",
      durum: "Kullanıcının niyeti: #{niyet}",
      adaylar: Katalog::PROBLEMLER.keys,
      kume: Katalog::PROBLEMLER
    )
    return nil unless problem

    celiski_adaylari = Katalog.celiskiler_icin(problem)
    celiski, celiski_karar = adim_karar_ver(
      baslik: "Adım 3a — Çelişki seçimi (Bu problemi çözerken ne bozulur / negatif etkilenir?)",
      soru: "Bu problemi çözerken en çok hangi teknik çelişki veya yan etki ortaya çıkar?",
      durum: "Niyet: #{niyet}\nSeçilen problem: #{Katalog.etiket(Katalog::PROBLEMLER, problem)}",
      adaylar: celiski_adaylari,
      kume: Katalog::CELISKILER
    )
    return nil unless celiski

    cozum_adaylari = Katalog.cozumler_icin(problem, celiski)
    cozum, cozum_karar = adim_karar_ver(
      baslik: "Adım 3b — TRIZ çözüm adayı seçimi",
      soru: "Bu problem ve çelişki için en uygun çözüm yaklaşımı hangisidir?",
      durum: "Niyet: #{niyet}\nProblem: #{Katalog.etiket(Katalog::PROBLEMLER, problem)}\n" \
             "Çelişki: #{Katalog.etiket(Katalog::CELISKILER, celiski)}",
      adaylar: cozum_adaylari,
      kume: Katalog::COZUMLER
    )
    return nil unless cozum

    sonuclar = [
      Puanlama.adim_sonucu(adim: "Problem", kullanici: problem, karar: problem_karar),
      Puanlama.adim_sonucu(adim: "Çelişki", kullanici: celiski, karar: celiski_karar),
      Puanlama.adim_sonucu(adim: "Çözüm", kullanici: cozum, karar: cozum_karar)
    ]
    kararlar = [problem_karar, celiski_karar, cozum_karar]

    yaz("")
    yaz(Renk.kalin("Adım 4 — Karne", aktif: @renkli))
    yaz(Karne.metin(sonuclar, kararlar, saglayici_adi: @istemci.saglayici_adi, renkli: @renkli))

    sonuclar
  end

  def niyet_al
    yaz("")
    yaz(Renk.kalin("Adım 1 — Niyet", aktif: @renkli))
    yaz("Hazır senaryolar (numara yazabilir veya kendi problemini girebilirsin):")
    Katalog::HAZIR_SENARYOLAR.each.with_index(1) do |senaryo, no|
      yaz("  #{no}. #{senaryo}")
    end

    MAX_BOS_NIYET.times do
      @cikti.print "Yaşadığın yazılım mühendisliği problemini / niyetini yaz: "
      satir = @girdi.gets
      if satir.nil?
        yaz("\nGirdi sonu algılandı, çıkılıyor.")
        return nil
      end

      temiz = satir.strip
      if !temiz.empty?
        numara = Integer(temiz, exception: false)
        if numara && (1..Katalog::HAZIR_SENARYOLAR.length).cover?(numara)
          secilen = Katalog::HAZIR_SENARYOLAR.fetch(numara - 1)
          yaz("Seçilen senaryo: #{secilen}")
          return secilen
        end
        return temiz
      end

      yaz(Renk.sari("Niyet boş olamaz. Lütfen bir problem yaz veya 1-#{Katalog::HAZIR_SENARYOLAR.length} seç.", aktif: @renkli))
    end

    yaz(Renk.kirmizi("Çok fazla boş girdi, oturum sonlandırılıyor.", aktif: @renkli))
    nil
  end

  def adim_karar_ver(baslik:, soru:, durum:, adaylar:, kume:)
    # Kullanıcı adayları okuyup seçerken model kararı arka planda paralel çalışır.
    model_isi = Thread.new do
      Thread.current.report_on_exception = false
      @istemci.sec(soru:, durum:, adaylar:, kume:)
    end

    yaz("")
    yaz(Renk.kalin(baslik, aktif: @renkli))
    adaylar.each.with_index(1) do |anahtar, no|
      bilgi = kume.fetch(anahtar)
      ek = bilgi[:triz] ? " [TRIZ: #{bilgi[:triz]}]" : ""
      yaz("  #{no}. #{bilgi.fetch(:etiket)} — #{bilgi.fetch(:aciklama)}#{ek}")
    end

    secilen = kullanicidan_secim_al(adaylar)
    unless secilen
      model_isi.kill
      return [nil, nil]
    end

    [secilen, model_isi.value]
  rescue StandardError
    model_isi&.kill
    raise
  end

  def kullanicidan_secim_al(adaylar)
    loop do
      @cikti.print "Seçimin (1-#{adaylar.length}): "
      satir = @girdi.gets
      if satir.nil?
        yaz("\nGirdi sonu algılandı, çıkılıyor.")
        return nil
      end

      numara = Integer(satir.strip, exception: false)
      if numara && (1..adaylar.length).cover?(numara)
        return adaylar.fetch(numara - 1)
      end

      yaz(Renk.sari("Geçersiz seçim. Lütfen 1 ile #{adaylar.length} arasında bir sayı gir.", aktif: @renkli))
    end
  end

  def yeni_tur_mu?
    @cikti.print "\nYeni tur? (e/h): "
    satir = @girdi.gets
    return false if satir.nil?

    satir.strip.downcase.start_with?("e")
  end

  def yaz(metin)
    @cikti.puts(metin)
  end
end
