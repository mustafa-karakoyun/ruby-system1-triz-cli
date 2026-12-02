# frozen_string_literal: true

require "tmpdir"
require_relative "test_helper"
require "yenilik/env_yukleyici"

class EnvYukleyiciTest < Minitest::Test
  def test_anahtar_deger_yukler
    Dir.mktmpdir do |dizin|
      yol = File.join(dizin, ".env")
      File.write(yol, "GEMINI_API_KEY=abc\n", encoding: "UTF-8")

      env = {}
      EnvYukleyici.yukle(yol, env: env)

      assert_equal "abc", env["GEMINI_API_KEY"]
    end
  end

  def test_yorum_bos_satir_ve_tirnaklari_isleyip_temizler
    Dir.mktmpdir do |dizin|
      yol = File.join(dizin, ".env")
      File.write(yol, <<~ENV_ICERIK, encoding: "UTF-8")
        # Yorum satırı

        GEMINI_API_KEY="tirnakli_deger"
        KARAR_SAGLAYICI='gemini'
        GECERSIZ_SATIR
      ENV_ICERIK

      env = {}
      EnvYukleyici.yukle(yol, env: env)

      assert_equal "tirnakli_deger", env["GEMINI_API_KEY"]
      assert_equal "gemini", env["KARAR_SAGLAYICI"]
      refute env.key?("GECERSIZ_SATIR")
    end
  end

  def test_onceden_ayarli_degiskenin_uzerine_yazmaz
    Dir.mktmpdir do |dizin|
      yol = File.join(dizin, ".env")
      File.write(yol, "GEMINI_API_KEY=dosyadaki\n", encoding: "UTF-8")

      env = { "GEMINI_API_KEY" => "terminaldeki" }
      EnvYukleyici.yukle(yol, env: env)

      assert_equal "terminaldeki", env["GEMINI_API_KEY"]
    end
  end

  def test_bos_deger_yazilmaz
    Dir.mktmpdir do |dizin|
      yol = File.join(dizin, ".env")
      File.write(yol, "GEMINI_API_KEY=\nTYPESAFE_API_KEY=\"\"\n", encoding: "UTF-8")

      env = {}
      EnvYukleyici.yukle(yol, env: env)

      assert_empty env
      assert_raises(KeyError) { env.fetch("GEMINI_API_KEY") }
    end
  end

  def test_dosya_yoksa_hata_vermez
    env = {}
    EnvYukleyici.yukle(File.join(Dir.tmpdir, "olmayan_env_#{Process.pid}"), env: env)

    assert_empty env
  end
end
