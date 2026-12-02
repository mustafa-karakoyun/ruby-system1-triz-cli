# frozen_string_literal: true

require "stringio"
require_relative "test_helper"
require_relative "fake_karar_istemcisi"
require "yenilik/oyun"
require "yenilik/karar_istemcisi"

class OyunTest < Minitest::Test
  def ornek_kararlar
    [
      Karar.new(
        secim: :yavaslik,
        olasiliklar: { yavaslik: 0.90, olceklenebilirlik: 0.07, other: 0.03 },
        guven: 0.90,
        uyan_var_mi: 0.95,
        sure_ms: 140
      ),
      Karar.new(
        secim: :tutarlilik_kaybi,
        olasiliklar: { tutarlilik_kaybi: 0.75, bellek_artisi: 0.20, other: 0.05 },
        guven: 0.75,
        uyan_var_mi: 0.92,
        sure_ms: 160
      ),
      Karar.new(
        secim: :onbellekleme,
        olasiliklar: { onbellekleme: 0.80, paralellestirme: 0.15, other: 0.05 },
        guven: 0.80,
        uyan_var_mi: 0.94,
        sure_ms: 180
      )
    ]
  end

  def test_tam_tur_dort_adim_ve_odev_satir_bicimi
    # Niyet: 1 (hazır senaryo: Uygulamam çok yavaş)
    # Problem: 1 (yavaslik)
    # Çelişki (yavaslik için 2. sırada tutarlilik_kaybi var): 2
    # Çözüm (yavaslik+tutarlilik_kaybi için 2. sırada kademeli_dogrulama var, ama 1=onbellekleme, testte 2 seçelim veya paralellestirme test edelim)
    # Burada yavaslik+bellek_artisi veya genel senaryoda 2. tercihi doğrulamak için:
    kararlar = [
      ornek_kararlar[0],
      Karar.new(
        secim: :bellek_artisi,
        olasiliklar: { bellek_artisi: 0.75, tutarlilik_kaybi: 0.20, other: 0.05 },
        guven: 0.75,
        uyan_var_mi: 0.92,
        sure_ms: 160
      ),
      Karar.new(
        secim: :onbellekleme,
        olasiliklar: { onbellekleme: 0.80, paralellestirme: 0.15, asenkron_kuyruk: 0.05 },
        guven: 0.80,
        uyan_var_mi: 0.94,
        sure_ms: 180
      )
    ]
    # yavaslik -> celiskiler: [bellek_artisi, tutarlilik_kaybi, karmasiklik_artisi, other] -> 1 = bellek_artisi
    # yavaslik + bellek_artisi -> cozumler: [asenkron_kuyruk, paralellestirme, parcalama, other] -> 2 = paralellestirme
    # Ama model kararında 1. onbellekleme (%80), 2. paralellestirme (%15) -> birebir ödev satırı!
    girdi = StringIO.new("1\n1\n1\n2\nh\n")
    cikti = StringIO.new
    istemci = FakeKararIstemcisi.new(kararlar:)

    Oyun.new(istemci:, girdi:, cikti:).calistir
    metin = cikti.string

    assert_includes metin, "Adım 1 — Niyet"
    assert_includes metin, "Adım 2 — Problem seçimi"
    assert_includes metin, "Adım 3a — Çelişki seçimi"
    assert_includes metin, "Adım 3b — TRIZ çözüm adayı seçimi"
    assert_includes metin, "Adım 4 — Karne"
    assert_includes metin, "=== KARNE ==="
    assert_includes metin, "Adım 2 (Problem):"
    assert_includes metin, "Adım 3a (Çelişki):"
    assert_includes metin, "Adım 3b (Çözüm): Model %80 Önbellekleme dedi (2. güçlü: %15 Paralelleştirme). Sen Paralelleştirme dedin → 2 ceza puanı."
    assert_equal 3, istemci.cagrilar.length
  end

  def test_gecersiz_numara_girildiginde_tekrar_sorar
    girdi = StringIO.new("Sayfa çok yavaş\nabc\n99\n1\n1\n1\nh\n")
    cikti = StringIO.new
    istemci = FakeKararIstemcisi.new(kararlar: ornek_kararlar)

    Oyun.new(istemci:, girdi:, cikti:).calistir

    assert_includes cikti.string, "Geçersiz seçim"
    assert_includes cikti.string, "=== KARNE ==="
  end

  def test_karar_hatasi_sahte_cevaba_dusmeden_yukselir
    girdi = StringIO.new("Uygulama yavaş\n1\n")
    cikti = StringIO.new
    istemci = FakeKararIstemcisi.new(hata: KararHatasi.new("API anahtarı geçersiz"))

    hata = assert_raises(KararHatasi) do
      Oyun.new(istemci:, girdi:, cikti:).calistir
    end

    assert_includes hata.message, "API anahtarı geçersiz"
    refute_includes cikti.string, "=== KARNE ==="
  end

  def test_bos_niyette_uc_deneme_sonra_cikar
    girdi = StringIO.new("\n\n\n")
    cikti = StringIO.new
    istemci = FakeKararIstemcisi.new

    Oyun.new(istemci:, girdi:, cikti:).calistir

    assert_includes cikti.string, "oturum sonlandırılıyor"
    assert_empty istemci.cagrilar
  end
end
