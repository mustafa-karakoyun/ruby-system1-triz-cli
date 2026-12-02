# AGENTS.md — Yazılım Mühendisliği için Yenilik Algoritması

## Amaç
Bu proje, yazılım mühendisliği problemlerini TRIZ tabanlı çelişki matrisi ile analiz eden ve kullanıcının seçimlerini gerçek zamanlı paralel çağrılan bir System 1 karar modeliyle (varsayılan: **Gemini Decision 1**, isteğe bağlı: **TypeSafe Jev**) karşılaştırıp puanlayan bir Ruby CLI uygulamasıdır.

## Çalıştırma
1. `.env.example` dosyasını `.env` olarak kopyala ve `GEMINI_API_KEY` değerini yaz (veya terminalde `export GEMINI_API_KEY=...` / PowerShell'de `$env:GEMINI_API_KEY="..."` tanımla).
2. Çalıştır:
   ```sh
   ruby yenilik.rb
   ```
3. İsteğe bağlı TypeSafe Jev kullanımı:
   ```sh
   export KARAR_SAGLAYICI=typesafe
   export TYPESAFE_API_KEY=...
   ruby yenilik.rb
   ```

## Testler
```sh
rake test
```
Alternatif:
```sh
ruby -Ilib -Itest -e 'Dir["test/**/*_test.rb"].each { require_relative it }'
```
Uyarı kontrolü:
```sh
ruby -w yenilik.rb
```

## Kesin Kurallar
1. **API anahtarı sızıntısı yasak:** Anahtarlar yalnızca `ENV.fetch("GEMINI_API_KEY")` veya `ENV.fetch("TYPESAFE_API_KEY")` ile okunur; koda, teste, README'ye, örnek çıktıya veya git geçmişine asla girmez. `.env` dosyası `.gitignore` içinde kalır.
2. **Sahte karar modeli yasak:** Uygulama çalışırken kararlar yalnızca gerçek Decision API'den gelir. `lib/` ve `yenilik.rb` içinde `rand`, `sample`, `shuffle` veya sabit cevap kullanılmaz. Anahtar yoksa veya API başarısızsa program anlaşılır hatayla durur (`fail-closed`). Fake/stub istemci yalnızca `test/` altında bulunur.
3. **Sohbet/üretken LLM yasak:** Normal sohbet modelleri (`generateContent`) kullanılmaz; yalnızca `/v1beta/decisions` (`gemini-decision-1`) veya `/v1/systemone` (`jev-latest`) kullanılır.
4. **Dil ve metaprogramlama yasakları:** Harici gem yok (yalnızca Ruby stdlib + Windows Uygulama Denetimi gibi `.so` engelleyen ortamlar için `JsonKodlayici` saf-Ruby yedeği). Monkey patch (`class String`, `class Hash`, `refine` vb.), `method_missing`, `respond_to_missing?`, `eval` yasaktır.
5. **Sessiz nil tuzakları:** Zorunlu Hash anahtarlarını `fetch` ile, iç içe JSON'u `dig` ile oku; kullanıcı sayı girdisini `to_i` yerine `Integer(girdi, exception: false)` ile doğrula.
6. **Symbol / String sınırı:** Uygulama içinde katalog anahtarları `Symbol`dür. `String` dönüşümleri yalnızca `Katalog.criteria` (Symbol→String) ve `KararIstemcisi` (String→Symbol) sınırında yapılır.
7. **Enumerable kullanımı:** Sayaçlı elle döngü yerine `max_by`, `min_by`, `sort_by`, `select`, `map`, `each.with_index(1)`, `sum` kullan.
8. **Git hijyeni:** Commit'ler kullanıcının kendi git kimliğiyle atılır; `git config user.name/email` değiştirilmez ve commit mesajlarına yapay zekâ imzası (`Co-Authored-By`, `Generated with` vb.) eklenmez.
9. **Uyarı sıfır:** Tüm kod ve testler `ruby -w` ile uyarısız çalışmalıdır.

## Klasör Yapısı ve Sorumluluklar
- `yenilik.rb` — Giriş noktası; `.env` yükler, `KararIstemcisi.ortamdan` ve `Oyun` başlatır, `KeyError` / `KararHatasi` yakalar.
- `lib/yenilik/env_yukleyici.rb` — `.env` dosyasını harici gem olmadan `ENV`'e yükler (mevcut değişkenin üzerine yazmaz).
- `lib/yenilik/katalog.rb` — Problem, çelişki, TRIZ çözüm kümeleri, çelişki matrisi ve hazır senaryolar.
- `lib/yenilik/karar.rb` — `Karar` değer nesnesi (`Data.define`), sıralama ve `belirsiz?` eşik kontrolü.
- `lib/yenilik/puanlama.rb` — `AdimSonucu` değer nesnesi, olasılık tabanlı puan/ceza ve rozet hesaplaması.
- `lib/yenilik/json_kodlayici.rb` — Standart `json` kütüphanesi sarmalayıcısı ve `.so` uzantısı engellenen sistemler için saf-Ruby JSON yedeği.
- `lib/yenilik/karar_istemcisi.rb` — `Net::HTTP` tabanlı Gemini Decision 1 / TypeSafe Jev istemcisi ve `KararHatasi`.
- `lib/yenilik/renk.rb` — ANSI renk yardımcıları (`NO_COLOR` ve TTY duyarlı).
- `lib/yenilik/karne.rb` — Hizalı karne tablosu, özet satırlar, belirsizlik uyarısı ve hız kıyas notu.
- `lib/yenilik/oyun.rb` — 4 adımlı oyun akışı, `Thread.new` ile paralel karar çağrısı ve tur döngüsü.
- `test/` — Minitest birim ve uçtan uca akış testleri (`FakeKararIstemcisi` yalnızca burada yer alır).

## Yeni Bir Karar Adımı Eklerken
1. **Katalog:** `lib/yenilik/katalog.rb` içine yeni kümeyi (Symbol anahtarlı, `.freeze`) ve gerekirse matris eşlemesini ekle.
2. **Test:** `test/katalog_test.rb` ve `test/puanlama_test.rb` (ve `test/oyun_test.rb`) dosyalarında yeni adımı ve puanlama davranışını doğrula.
3. **İstemci çağrısı:** `lib/yenilik/oyun.rb` içinde seçenekleri yazdırmadan hemen önce `Thread.new { @istemci.sec(...) }` ile paralel çağrı başlatıp kullanıcı seçiminden sonra `thread.value` ile `Karar` nesnesini al.
4. **Karne satırı:** `lib/yenilik/karne.rb` içindeki `KUMELER` haritasına yeni adım adını ve kümesini ekleyip `test/karne_test.rb` ile satır/tablo çıktısını doğrula.
