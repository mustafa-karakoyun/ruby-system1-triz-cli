# frozen_string_literal: true

module Renk
  module_function

  KODLAR = {
    yesil: "32",
    kirmizi: "31",
    sari: "33",
    kalin: "1"
  }.freeze

  def renkli?(cikti = $stdout, env: ENV)
    return false if env.key?("NO_COLOR") && !env["NO_COLOR"].to_s.empty?

    cikti.respond_to?(:tty?) && cikti.tty?
  end

  def uygula(kod_adi, metin, aktif: true)
    return metin.to_s unless aktif

    kod = KODLAR.fetch(kod_adi)
    "\e[#{kod}m#{metin}\e[0m"
  end

  def yesil(metin, aktif: true)
    uygula(:yesil, metin, aktif:)
  end

  def kirmizi(metin, aktif: true)
    uygula(:kirmizi, metin, aktif:)
  end

  def sari(metin, aktif: true)
    uygula(:sari, metin, aktif:)
  end

  def kalin(metin, aktif: true)
    uygula(:kalin, metin, aktif:)
  end
end
