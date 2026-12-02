# frozen_string_literal: true

require "net/https"
require "uri"
require_relative "json_kodlayici"
require_relative "katalog"
require_relative "karar"

class KararHatasi < StandardError; end

class KararIstemcisi
  SAGLAYICILAR = {
    gemini: {
      ad: "Gemini Decision 1",
      url: URI("https://generativelanguage.googleapis.com/v1beta/decisions"),
      model: "gemini-decision-1",
      env: "GEMINI_API_KEY",
      durum_alani: "input",
      basliklar: ->(anahtar) { { "x-goog-api-key" => anahtar } }
    }.freeze,
    typesafe: {
      ad: "TypeSafe Jev",
      url: URI("https://api.typesafe.ai/v1/systemone"),
      model: "jev-latest",
      env: "TYPESAFE_API_KEY",
      durum_alani: "state",
      basliklar: ->(anahtar) { { "Authorization" => "Bearer #{anahtar}" } }
    }.freeze
  }.freeze

  OPEN_TIMEOUT_SN = 5
  READ_TIMEOUT_SN = 10

  def self.ortamdan(env: ENV, http: Net::HTTP)
    saglayici_adi = env.fetch("KARAR_SAGLAYICI", "gemini").strip
    saglayici = saglayici_adi.empty? ? :gemini : saglayici_adi.to_sym
    ayar = SAGLAYICILAR.fetch(saglayici) do
      raise KararHatasi, "Bilinmeyen karar sağlayıcısı: '#{saglayici_adi}'. Geçerli değerler: gemini, typesafe."
    end

    env_anahtari = ayar.fetch(:env)
    api_key = env.fetch(env_anahtari)
    raise KeyError.new("key not found: #{env_anahtari.inspect}", key: env_anahtari) if api_key.strip.empty?

    new(saglayici:, api_key:, http:)
  end

  def initialize(saglayici:, api_key:, http: Net::HTTP)
    @ayar = SAGLAYICILAR.fetch(saglayici) do
      raise KararHatasi, "Bilinmeyen karar sağlayıcısı: #{saglayici}"
    end
    @saglayici = saglayici
    @api_key = api_key
    @http = http
  end

  def saglayici_adi
    @ayar.fetch(:ad)
  end

  def inspect
    "#<#{self.class.name} saglayici=#{@saglayici.inspect}>"
  end

  def sec(soru:, durum:, adaylar:, kume:)
    govde = istek_govdesi(soru:, durum:, adaylar:, kume:)
    baslangic_ms = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)
    yanit = gonder(govde)
    sure_ms = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - baslangic_ms

    cozumle(yanit:, adaylar:, kume:, sure_ms:)
  end

  private

  def istek_govdesi(soru:, durum:, adaylar:, kume:)
    {
      "model" => @ayar.fetch(:model),
      @ayar.fetch(:durum_alani) => durum,
      "questions" => {
        "secim" => {
          "type" => "choice",
          "instructions" => soru,
          "criteria" => Katalog.criteria(kume, adaylar)
        },
        "uyan_var_mi" => {
          "type" => "noul",
          "instructions" => "Seçeneklerden en az biri bu niyeti veya durumu gerçekten karşılıyor."
        }
      }
    }
  end

  def gonder(govde)
    uri = @ayar.fetch(:url)
    istek = Net::HTTP::Post.new(uri)
    istek["Content-Type"] = "application/json"
    @ayar.fetch(:basliklar).call(@api_key).each { |ad, deger| istek[ad] = deger }
    istek.body = JsonKodlayici.generate(govde)

    @http.start(
      uri.hostname,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: OPEN_TIMEOUT_SN,
      read_timeout: READ_TIMEOUT_SN
    ) do |baglanti|
      baglanti.request(istek)
    end
  rescue Net::OpenTimeout, Net::ReadTimeout, Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError => e
    raise KararHatasi, "Karar modeline ulaşılamadı (#{e.class}): #{e.message}"
  end

  def cozumle(yanit:, adaylar:, kume:, sure_ms:)
    durum_kodu = Integer(yanit.code)
    denetle_http_durumu(durum_kodu)

    veri = JsonKodlayici.parse(yanit.body)
    secim_verisi = veri.dig("answers", "secim") || raise(KararHatasi, "Cevapta 'secim' yok")
    olasilik_ham = secim_verisi.fetch("probabilities") do
      raise KararHatasi, "Cevapta 'probabilities' alanı yok"
    end

    olasiliklar = olasilik_ham.to_h do |ad, olasilik|
      sembol = dogrula_secenek(ad, adaylar:, kume:)
      [sembol, Float(olasilik)]
    end

    secilen_ad = secim_verisi.fetch("choice") { raise KararHatasi, "Cevapta 'choice' alanı yok" }
    secim = dogrula_secenek(secilen_ad, adaylar:, kume:)
    guven = Float(secim_verisi.fetch("confidence", olasiliklar.fetch(secim)))
    uyan_var_mi = Float(veri.dig("answers", "uyan_var_mi", "noul") || 0.0)

    Karar.new(secim:, olasiliklar:, guven:, uyan_var_mi:, sure_ms:)
  rescue JsonKodlayici::Hata, TypeError, ArgumentError => e
    raise KararHatasi, "Karar modelinden geçersiz JSON cevabı: #{e.message}"
  end

  def denetle_http_durumu(durum_kodu)
    case durum_kodu
    when 200..299
      nil
    when 401, 403
      raise KararHatasi, "API anahtarı geçersiz veya yetkisiz (HTTP #{durum_kodu})."
    when 429
      raise KararHatasi, "Karar API kota veya hız limiti aşıldı (HTTP 429)."
    else
      raise KararHatasi, "Karar modeline ulaşılamadı (HTTP #{durum_kodu})."
    end
  end

  def dogrula_secenek(ad, adaylar:, kume:)
    sembol = ad.to_sym
    unless kume.key?(sembol) && adaylar.include?(sembol)
      raise KararHatasi, "Model katalog dışı seçenek döndürdü: #{ad}"
    end

    sembol
  end
end
