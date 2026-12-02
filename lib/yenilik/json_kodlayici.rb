# frozen_string_literal: true

begin
  require "json"
  STDLIB_JSON_YUKLU = true
rescue LoadError
  STDLIB_JSON_YUKLU = false
end

module JsonKodlayici
  class Hata < StandardError; end

  module_function

  def parse(metin)
    if STDLIB_JSON_YUKLU
      begin
        ::JSON.parse(metin)
      rescue ::JSON::ParserError => e
        raise Hata, e.message
      end
    else
      saf_parse(metin)
    end
  end

  def generate(deger)
    if STDLIB_JSON_YUKLU
      ::JSON.generate(deger)
    else
      saf_generate(deger)
    end
  end

  def saf_parse(metin)
    raise Hata, "JSON metni String olmalı" unless metin.is_a?(String)

    SafAyristirici.new(metin).coz
  end

  def saf_generate(deger)
    case deger
    when nil
      "null"
    when true
      "true"
    when false
      "false"
    when Integer, Float
      raise Hata, "Geçersiz sayı: #{deger}" if deger.is_a?(Float) && (deger.nan? || deger.infinite?)

      deger.to_s
    when String, Symbol
      metni_kodla(deger.to_s)
    when Array
      "[#{deger.map { |oge| saf_generate(oge) }.join(",")}]"
    when Hash
      ciftler = deger.map { |anahtar, icerik| "#{metni_kodla(anahtar.to_s)}:#{saf_generate(icerik)}" }
      "{#{ciftler.join(",")}}"
    else
      raise Hata, "JSON'a dönüştürülemiyor: #{deger.class}"
    end
  end

  KACIS_HARITASI = {
    '"' => '\"',
    "\\" => "\\\\",
    "\b" => '\b',
    "\f" => '\f',
    "\n" => '\n',
    "\r" => '\r',
    "\t" => '\t'
  }.freeze

  def metni_kodla(metin)
    utf8 = metin.encode("UTF-8")
    ic = +""
    utf8.each_char do |karakter|
      kacis = KACIS_HARITASI[karakter]
      if kacis
        ic << kacis
      elsif karakter.ord < 0x20
        ic << format("\\u%04x", karakter.ord)
      else
        ic << karakter
      end
    end
    "\"#{ic}\""
  end
  private_class_method :metni_kodla

  class SafAyristirici
    TEK_KACIS = {
      '"' => '"',
      "\\" => "\\",
      "/" => "/",
      "b" => "\b",
      "f" => "\f",
      "n" => "\n",
      "r" => "\r",
      "t" => "\t"
    }.freeze

    def initialize(metin)
      @metin = metin.encode("UTF-8")
      @konum = 0
      @uzunluk = @metin.length
    end

    def coz
      bosluk_atla
      sonuc = deger_oku
      bosluk_atla
      raise Hata, "JSON sonunda beklenmeyen karakter (konum #{@konum})" if @konum < @uzunluk

      sonuc
    end

    private

    def bosluk_atla
      while @konum < @uzunluk && [" ", "\t", "\n", "\r"].include?(@metin[@konum])
        @konum += 1
      end
    end

    def deger_oku
      raise Hata, "Beklenmeyen JSON sonu" if @konum >= @uzunluk

      case @metin[@konum]
      when "{" then nesne_oku
      when "[" then dizi_oku
      when '"' then metin_oku
      when "t" then sabit_oku("true", true)
      when "f" then sabit_oku("false", false)
      when "n" then sabit_oku("null", nil)
      when "-", "0".."9" then sayi_oku
      else
        raise Hata, "Beklenmeyen karakter '#{@metin[@konum]}' (konum #{@konum})"
      end
    end

    def nesne_oku
      tuket("{")
      bosluk_atla
      sonuc = {}
      if @metin[@konum] == "}"
        @konum += 1
        return sonuc
      end

      loop do
        bosluk_atla
        raise Hata, "Nesne anahtarı metin olmalı (konum #{@konum})" unless @metin[@konum] == '"'

        anahtar = metin_oku
        bosluk_atla
        tuket(":")
        bosluk_atla
        sonuc[anahtar] = deger_oku
        bosluk_atla

        case @metin[@konum]
        when ","
          @konum += 1
        when "}"
          @konum += 1
          return sonuc
        else
          raise Hata, "Nesnede ',' veya '}' bekleniyordu (konum #{@konum})"
        end
      end
    end

    def dizi_oku
      tuket("[")
      bosluk_atla
      sonuc = []
      if @metin[@konum] == "]"
        @konum += 1
        return sonuc
      end

      loop do
        bosluk_atla
        sonuc << deger_oku
        bosluk_atla

        case @metin[@konum]
        when ","
          @konum += 1
        when "]"
          @konum += 1
          return sonuc
        else
          raise Hata, "Dizide ',' veya ']' bekleniyordu (konum #{@konum})"
        end
      end
    end

    def metin_oku
      tuket('"')
      tampon = +""

      while @konum < @uzunluk
        karakter = @metin[@konum]
        @konum += 1

        return tampon if karakter == '"'

        if karakter == "\\"
          tampon << kacis_oku
        elsif karakter.ord < 0x20
          raise Hata, "Metin içinde kaçışsız kontrol karakteri"
        else
          tampon << karakter
        end
      end

      raise Hata, "Kapanmamış JSON metni"
    end

    def kacis_oku
      raise Hata, "Eksik kaçış dizisi" if @konum >= @uzunluk

      kacis = @metin[@konum]
      @konum += 1
      return TEK_KACIS[kacis] if TEK_KACIS.key?(kacis)
      return unicode_oku if kacis == "u"

      raise Hata, "Geçersiz kaçış dizisi: \\#{kacis}"
    end

    def unicode_oku
      kod = hex4_oku
      if (0xD800..0xDBFF).cover?(kod) && @metin[@konum, 2] == '\u'
        @konum += 2
        alt = hex4_oku
        raise Hata, "Geçersiz UTF-16 vekil çifti" unless (0xDC00..0xDFFF).cover?(alt)

        kod = 0x10000 + ((kod - 0xD800) << 10) + (alt - 0xDC00)
      end

      [kod].pack("U")
    end

    def hex4_oku
      parca = @metin[@konum, 4]
      raise Hata, "Eksik \\uXXXX kaçış dizisi" if parca.nil? || parca.length < 4 || !parca.match?(/\A[0-9a-fA-F]{4}\z/)

      @konum += 4
      Integer(parca, 16)
    end

    def sabit_oku(kelime, deger)
      raise Hata, "Geçersiz JSON sabiti (konum #{@konum})" unless @metin[@konum, kelime.length] == kelime

      @konum += kelime.length
      deger
    end

    def sayi_oku
      parca = @metin[@konum..]&.match(/\A-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?/)
      raise Hata, "Geçersiz JSON sayısı (konum #{@konum})" if parca.nil?

      ham = parca[0]
      @konum += ham.length
      if ham.include?(".") || ham.include?("e") || ham.include?("E")
        Float(ham)
      else
        Integer(ham, 10)
      end
    end

    def tuket(beklenen)
      raise Hata, "'#{beklenen}' bekleniyordu (konum #{@konum})" unless @metin[@konum] == beklenen

      @konum += 1
    end
  end
end
