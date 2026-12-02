# frozen_string_literal: true

require_relative "test_helper"
require "yenilik/json_kodlayici"

class JsonKodlayiciTest < Minitest::Test
  def test_saf_roundtrip_ic_ice_veri_ve_turkce_karakter
    veri = {
      "model" => "gemini-decision-1",
      "input" => "Satır 1\n\"Özel\" \\ çğıöşü 🚀",
      "sayilar" => [0, -12, 0.85, 1.5e-2],
      "bayraklar" => [true, false, nil]
    }

    json = JsonKodlayici.saf_generate(veri)
    cozulen = JsonKodlayici.saf_parse(json)

    assert_equal veri, cozulen
  end

  def test_unicode_kacis_ve_vekil_cifti
    cozulen = JsonKodlayici.saf_parse('{"metin":"\u00e7\u011f\uD83D\uDE80"}')
    assert_equal "çğ🚀", cozulen["metin"]
  end

  def test_gecersiz_json_hata_firlatir
    assert_raises(JsonKodlayici::Hata) { JsonKodlayici.saf_parse("{bozuk") }
    assert_raises(JsonKodlayici::Hata) { JsonKodlayici.saf_parse('{"a": 1} ekstra') }
    assert_raises(JsonKodlayici::Hata) { JsonKodlayici.saf_parse("") }
  end
end
