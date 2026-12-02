# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("lib", __dir__))

require "yenilik/env_yukleyici"
require "yenilik/karar_istemcisi"
require "yenilik/oyun"
require "yenilik/renk"

if $stdout.respond_to?(:set_encoding)
  $stdout.set_encoding(Encoding::UTF_8)
end
if $stdin.respond_to?(:set_encoding)
  $stdin.set_encoding(Encoding::UTF_8)
end

EnvYukleyici.yukle

begin
  istemci = KararIstemcisi.ortamdan
  Oyun.new(istemci:).calistir
rescue KeyError => e
  renkli = Renk.renkli?($stderr)
  eksik = e.key || "API_KEY"
  $stderr.puts(Renk.kirmizi("Hata: #{eksik} ortam değişkenini ayarla, bkz. README.", aktif: renkli))
  exit 1
rescue KararHatasi => e
  renkli = Renk.renkli?($stderr)
  $stderr.puts(Renk.kirmizi("Karar hatası: #{e.message}", aktif: renkli))
  exit 1
rescue Interrupt
  puts "\nOturum sonlandırıldı."
end
