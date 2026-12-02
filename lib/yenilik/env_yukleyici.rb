# frozen_string_literal: true

module EnvYukleyici
  module_function

  # .env satırlarını okuyup ENV'e yazar. Zaten ayarlı olan değişkenin ÜZERİNE YAZMAZ
  # (terminalde export edilen değer önceliklidir). Dosya yoksa sessizce hiçbir şey yapmaz;
  # anahtar eksikliği zaten KararIstemcisi.ortamdan içindeki ENV.fetch ile gürültülü yakalanır.
  def yukle(yol = File.expand_path("../../.env", __dir__), env: ENV)
    return unless File.exist?(yol)

    File.foreach(yol, chomp: true, encoding: "UTF-8") do |satir|
      satir = satir.strip
      next if satir.empty? || satir.start_with?("#")

      anahtar, deger = satir.split("=", 2)
      next if deger.nil?

      deger = temizle_tirnak(deger.strip)
      env[anahtar.strip] ||= deger unless deger.empty?
    end
  end

  def temizle_tirnak(deger)
    if (deger.start_with?('"') && deger.end_with?('"')) ||
       (deger.start_with?("'") && deger.end_with?("'"))
      deger[1..-2]
    else
      deger
    end
  end
  private_class_method :temizle_tirnak
end
