# frozen_string_literal: true

require_relative "test_helper"
require "yenilik/karar_istemcisi"

class KararIstemcisiTest < Minitest::Test
  StubYanit = Struct.new(:code, :body)

  class StubHttp
    attr_reader :son_uri_params, :son_istek, :son_govde

    def initialize(yanit: nil, hata: nil)
      @yanit = yanit
      @hata = hata
    end

    def start(host, port, **opts)
      @son_uri_params = { host:, port:, opts: }
      yield self
    end

    def request(istek)
      @son_istek = istek
      @son_govde = JsonKodlayici.parse(istek.body)
      raise @hata if @hata

      @yanit
    end
  end

  def basarili_govde
    JsonKodlayici.generate(
      {
        "answers" => {
          "secim" => {
            "type" => "choice",
            "choice" => "yavaslik",
            "confidence" => 0.84,
            "probabilities" => {
              "yavaslik" => 0.84,
              "teknik_borc" => 0.11,
              "other" => 0.05
            }
          },
          "uyan_var_mi" => {
            "type" => "noul",
            "noul" => 0.96,
            "confidence" => 0.96
          }
        }
      }
    )
  end

  def test_basarili_json_dogru_karar_doner
    http = StubHttp.new(yanit: StubYanit.new("200", basarili_govde))
    istemci = KararIstemcisi.new(saglayici: :gemini, api_key: "gizli_test_anahtari", http:)

    karar = istemci.sec(
      soru: "Problem nedir?",
      durum: "Sayfalar 8 saniyede açılıyor",
      adaylar: %i[yavaslik teknik_borc other],
      kume: Katalog::PROBLEMLER
    )

    assert_equal :yavaslik, karar.secim
    assert_in_delta 0.84, karar.guven, 0.001
    assert_in_delta 0.96, karar.uyan_var_mi, 0.001
    assert_equal %i[yavaslik teknik_borc other], karar.olasiliklar.keys
    assert karar.olasiliklar.values.all? { |deger| deger.is_a?(Float) }
    assert_kind_of Integer, karar.sure_ms
  end

  def test_answers_secim_eksikse_karar_hatasi
    http = StubHttp.new(yanit: StubYanit.new("200", JsonKodlayici.generate({ "answers" => {} })))
    istemci = KararIstemcisi.new(saglayici: :gemini, api_key: "gizli", http:)

    hata = assert_raises(KararHatasi) do
      istemci.sec(soru: "Soru", durum: "Durum", adaylar: %i[yavaslik other], kume: Katalog::PROBLEMLER)
    end
    assert_includes hata.message, "secim"
  end

  def test_401_hatasinda_anahtar_mesajda_gecmez
    gizli = "test-gizli-anahtar-123"
    http = StubHttp.new(yanit: StubYanit.new("401", "{}"))
    istemci = KararIstemcisi.new(saglayici: :gemini, api_key: gizli, http:)

    hata = assert_raises(KararHatasi) do
      istemci.sec(soru: "Soru", durum: "Durum", adaylar: %i[yavaslik other], kume: Katalog::PROBLEMLER)
    end

    assert_includes hata.message, "geçersiz"
    refute_includes hata.message, gizli
    refute_includes istemci.inspect, gizli
  end

  def test_katalog_disi_secenek_karar_hatasi_firlatir
    govde = JsonKodlayici.generate(
      {
        "answers" => {
          "secim" => {
            "choice" => "uydurma_secenek",
            "confidence" => 0.9,
            "probabilities" => { "uydurma_secenek" => 0.9, "yavaslik" => 0.1 }
          },
          "uyan_var_mi" => { "noul" => 0.9 }
        }
      }
    )
    http = StubHttp.new(yanit: StubYanit.new("200", govde))
    istemci = KararIstemcisi.new(saglayici: :gemini, api_key: "gizli", http:)

    hata = assert_raises(KararHatasi) do
      istemci.sec(soru: "Soru", durum: "Durum", adaylar: %i[yavaslik other], kume: Katalog::PROBLEMLER)
    end
    assert_includes hata.message, "katalog dışı"
  end

  def test_istek_govdesi_criteria_yalniz_adaylari_ve_string_anahtarlari_icerir
    http = StubHttp.new(yanit: StubYanit.new("200", basarili_govde))
    istemci = KararIstemcisi.new(saglayici: :gemini, api_key: "gizli_gemini", http:)

    istemci.sec(
      soru: "Problem nedir?",
      durum: "Yavaş",
      adaylar: %i[yavaslik teknik_borc other],
      kume: Katalog::PROBLEMLER
    )

    kriterler = http.son_govde.dig("questions", "secim", "criteria")
    assert_equal %w[yavaslik teknik_borc other], kriterler.keys
    assert_equal "gemini-decision-1", http.son_govde["model"]
    assert_equal "Yavaş", http.son_govde["input"]
    refute http.son_govde.key?("state")
    assert_equal "gizli_gemini", http.son_istek["x-goog-api-key"]
  end

  def test_typesafe_saglayicisi_state_ve_bearer_kullanir
    http = StubHttp.new(yanit: StubYanit.new("200", basarili_govde))
    istemci = KararIstemcisi.new(saglayici: :typesafe, api_key: "gizli_jev", http:)

    istemci.sec(
      soru: "Problem nedir?",
      durum: "Yavaş",
      adaylar: %i[yavaslik teknik_borc other],
      kume: Katalog::PROBLEMLER
    )

    assert_equal "jev-latest", http.son_govde["model"]
    assert_equal "Yavaş", http.son_govde["state"]
    refute http.son_govde.key?("input")
    assert_equal "Bearer gizli_jev", http.son_istek["Authorization"]
    assert_equal "TypeSafe Jev", istemci.saglayici_adi
  end

  def test_ortamdan_saglayici_ve_anahtar_kurulumu
    gemini = KararIstemcisi.ortamdan(env: { "GEMINI_API_KEY" => "abc" }, http: StubHttp.new)
    assert_equal "Gemini Decision 1", gemini.saglayici_adi

    typesafe = KararIstemcisi.ortamdan(
      env: { "KARAR_SAGLAYICI" => "typesafe", "TYPESAFE_API_KEY" => "xyz" },
      http: StubHttp.new
    )
    assert_equal "TypeSafe Jev", typesafe.saglayici_adi

    assert_raises(KararHatasi) do
      KararIstemcisi.ortamdan(env: { "KARAR_SAGLAYICI" => "xyz", "GEMINI_API_KEY" => "abc" })
    end

    assert_raises(KeyError) do
      KararIstemcisi.ortamdan(env: {})
    end
  end
end
