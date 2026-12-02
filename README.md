# Yazılım Mühendisliği için Yenilik Algoritması (`ruby yenilik.rb`)

Yazılım mühendisliği problemlerini TRIZ tabanlı çelişki matrisiyle analiz eden, kullanıcının seçimlerini arka planda paralel çağrılan bir **System 1 karar modeli** (varsayılan: **Gemini Decision 1**, isteğe bağlı: **TypeSafe Jev**) ile karşılaştırıp olasılık tabanlı puanlayan interaktif Ruby CLI uygulaması.

---

## 1. Akış Şeması

```text
[1. Niyet / Hazır Senaryo]
          │
          ▼
[2. Problem Seçimi] ◄───────── (Paralel Thread: Decision API)
          │
          ▼
[3a. Teknik Çelişki Seçimi] ◄── (Paralel Thread: Decision API)
          │
          ▼
[3b. TRIZ Çözüm Adayı] ◄────── (Paralel Thread: Decision API)
          │
          ▼
[4. Renkli Tablo Karne + Fail-Closed Uyarı + Hız Kıyas Notu + Rozet]
```

> Kullanıcı seçimini yapmadan modelin cevabı ekrana yazdırılmaz.

---

## 2. Kurulum ve Çalıştırma

### Gereksinimler
- **Ruby 3.4+** (`.ruby-version`: `3.4`; Ruby 3.4 ve 4.0 ile uyumlu)
- Harici gem yoktur; yalnızca Ruby standart kütüphanesi (`net/http`, `uri`, `json`, `minitest`, `rake`) kullanılır. *(Not: Windows Uygulama Denetimi gibi `json/ext/parser.so` yerel uzantısını engelleyen ortamlarda otomatik olarak saf-Ruby `JsonKodlayici` yedeği devreye girer.)*

### API Anahtarı Alma
- **Gemini Decision 1 (varsayılan, ücretsiz katman):** [Google AI Studio](https://aistudio.google.com) → **Create API key** (kredi kartı gerekmez; 200 istek/dk, 10.000 istek/gün ücretsiz katman).
- **TypeSafe Jev (isteğe bağlı):** [TypeSafe Console](https://console.typesafe.ai/keys) üzerinden anahtar oluşturabilirsiniz.

### Ortam Değişkenleri ve Çalıştırma
1. Örnek ortam dosyasını kopyalayın (`.env` dosyası `.gitignore` içindedir, repoya asla girmez):
   ```sh
   cp .env.example .env
   ```
2. `.env` dosyasına anahtarınızı yazın:
   ```dotenv
   KARAR_SAGLAYICI=gemini
   GEMINI_API_KEY=anahtariniz
   ```
   Alternatif olarak doğrudan terminalde tanımlayabilirsiniz (terminaldeki değer `.env` dosyasından önceliklidir):
   - **macOS / Linux (bash/zsh):**
     ```sh
     export GEMINI_API_KEY="anahtariniz"
     ```
   - **Windows PowerShell:**
     ```powershell
     $env:GEMINI_API_KEY="anahtariniz"
     ```
3. Uygulamayı başlatın:
   ```sh
   ruby yenilik.rb
   ```
4. İsteğe bağlı olarak **TypeSafe Jev** sağlayıcısına geçmek için:
   ```sh
   export KARAR_SAGLAYICI=typesafe
   export TYPESAFE_API_KEY="anahtariniz"
   ruby yenilik.rb
   ```
5. Testleri çalıştırın:
   ```sh
   rake test
   ```

---

## 3. Neden System 1 Karar Modeli? Neden Gemini Decision 1?

Geleneksel üretken LLM'ler (`generateContent` / sohbet modelleri) cevabı token token serbest metin olarak üretir; uygulama tarafında ayrıştırma (parsing) gerektirir ve saniyeler sürer.

Buna karşılık **System 1 karar modelleri** (Gemini Decision 1 ve TypeSafe Jev):
- Serbest metin üretmez (`0` output token); tanımlı seçenekler (`choice`) ve doğrulama soruları (`noul`) için doğrudan **kalibre edilmiş olasılıklar** ve **güven skoru** döndürür.
- Ayrıştırma veya regex gerektirmez; doğrudan tipli sayısal çıktı verir.
- Milisaniye düzeyinde yanıt verir.

Bu uygulama varsayılan olarak ödev kapsamında izin verilen ücretsiz Decision API'yi (**Gemini Decision 1** — `POST https://generativelanguage.googleapis.com/v1beta/decisions`, model: `gemini-decision-1`) kullanır; aynı `KararIstemcisi` sınıfı tek bir `KARAR_SAGLAYICI=typesafe` ortam değişkeniyle **TypeSafe Jev**'e (`POST https://api.typesafe.ai/v1/systemone`, model: `jev-latest`) geçer.

---

## 4. Araştırma: Fortune 500 + Jev Kullanım Senaryosu

TypeSafe, 9 Ekim 2026 tarihli Series A duyurusunda Fortune 500 şirketlerinin yaklaşık üçte birinin Jev kullandığını öne sürmüştür; yatırımcı a16z ise bu oranı %25 olarak ifade etmiştir. **Şirket isimleri açıklanmamıştır.** *(Uyarı: Bu iddialar şirket ve yatırımcı kaynaklıdır; bağımsız olarak denetlenmemiştir.)*

Kaynaklar:
- [Channel Insider — TypeSafe AI 870M Funding & Jev](https://www.channelinsider.com/ai/news-typesafe-ai-870-million-funding-jev-model/)
- [ModelSystem One — TypeSafe Series A 870M](https://modelsystem.one/news/typesafe-series-a-870m/)
- [Implicator AI — TypeSafe AI Raises $870M for Jev](https://www.implicator.ai/typesafe-ai-raises-870-million-for-jev-as-openai-amazon-and-cloudflare-ship-rivals/)

TypeSafe Fortune 500 müşterilerinin adını açıklamamıştır; aşağıdaki senaryo, bir Fortune 500 şirketinin tasarım ortağı olduğu, kaynağıyla doğrulanabilir en somut örnektir:

### Ana Senaryo — Sardine (Dolandırıcılık Önleme): Web360 + Jev ve Fortune 500 Tasarım Ortağı
- **Kaynak:** [Sardine Blog — Real-Time Fraud Detection with TypeSafe AI Jev](https://www.sardine.ai/blog/typesafe-ai-jev-fraud-detection) (2 Kasım 2026)
- **Problem:** Gerçek zamanlı dolandırıcılık kararları:
  1. Bir dolandırıcılık halkasına ait 29 kart işleminin skorlanması,
  2. Hesap açılışında ad–e-posta uyumsuzluğu tespiti,
  3. KYB (işletme doğrulama) risk kontrollerinin otomasyonu.
- **Neden LLM değil Jev?** Sardine'in aktardığına göre Jev çağrı başına yaklaşık **100 ms** sürmüştür; makale LLM'lerin saniyeler sürdüğünü ve canlı ödeme/giriş kararları için fazla yavaş kaldığını belirtmektedir. Maliyet, Claude Sonnet çalıştırmasının yaklaşık **1/25'i** düzeyindedir (29 karar toplam ~0,001 \$, Sonnet ~0,028 \$). Halka işlemlerinde Jev 29 işlemden **27'sini (%93)** yakalarken Sonnet 18'ini (%62) yakalamış, aynı ataktaki 12 işlemi tutarlı biçimde yüksek riskli olarak skorlamıştır.
- **Fortune 500 bağlantısı:** Makalede birebir *"We're finalizing the combined Web360 and Jev build with a Fortune 500 company as design partner."* ifadesi yer almaktadır; tasarım ortağı şirketin adı açıklanmamıştır.

**Destekleyici kaynaklar:**
- [TypeSafe — Introducing System One Models and Jev](https://typesafe.ai/blog/introducing-system-one-models-and-jev) · [TypeSafe Docs](https://docs.typesafe.ai/introduction)
- [LogRocket — Jev vs. LLMs (bağımsız değerlendirme; yoğun yükte ~10 kat hız sınırı)](https://blog.logrocket.com/jev-vs-llms/)
- [SmartScope — Jev maliyet/gecikme analizi (TypeSafe iş akışı testi: GPT-5.6 Terra 10,1 sn/vaka, Jev 0,4 sn/vaka)](https://smartscope.blog/en/blog/jev-typesafe-decision-model-cost-latency/)
- [Flavio Copes — Gemini Decisions API](https://flaviocopes.com/gemini-decisions-api/)

---

## 5. Puanlama ve Fail-Closed Kuralları

Her adımda modelden hem seçmeli (`choice`) hem de *"Seçeneklerden en az biri bu niyeti/durumu gerçekten karşılıyor"* (`noul`) cevabı alınır.

### Belirsizlik (Fail-Closed) Eşikleri
`Karar#belirsiz?` aşağıdaki koşullardan biri sağlandığında `true` döner (`Puanlama::NOUL_ESIK = 0.5`, `Puanlama::GUVEN_ESIK = 0.4`):
- Modelin seçimi `:other` ise, **veya**
- `uyan_var_mi` (`noul` olasılığı) `< 0.5` ise, **veya**
- `guven` (`confidence`) `< 0.4` ise.

### Puan / Ceza Tablosu

| Durum | Puan | Ceza |
|---|---|---|
| Kullanıcı = modelin 1. tercihi | `+(p_kullanici * 10).round` | `0` |
| Kullanıcı = modelin 2. tercihi | `0` | `2` |
| Kullanıcı = 3. veya daha alt tercih | `0` | `4` |
| Model belirsiz (`belirsiz?` true) | `0` (`⚠` uyarısı gösterilir) | `0` |
| Kullanıcı `:other` seçti ve model de belirsiz | `+3` (doğru uyarı bonusu) | `0` |

### Rozetler
- **0 ceza:** `TRIZ Ustası`
- **1–4 ceza:** `Çelişki Avcısı`
- **5 ve üzeri ceza:** `Çırak Mühendis`

---

## 6. TRIZ Uyarlaması

> **Not:** Aşağıdaki çözüm eşlemesi, klasik TRIZ ilkelerinin yazılım mühendisliği problemlerine **bu projeye özgü yapılmış uyarlamasıdır**; resmi bir TRIZ tablosu değildir.

| Anahtar | Etiket | Uyarlanan TRIZ İlkesi |
|---|---|---|
| `:onbellekleme` | Önbellekleme | #10 Ön eylem: işi önceden yap, sonucu sakla |
| `:paralellestirme` | Paralelleştirme | #1 Parçalama: işi bağımsız parçalara böl |
| `:kademeli_dogrulama` | Kademeli doğrulama | #3 Yerel kalite: her katmana uygun kontrol |
| `:soyutlama` | Soyutlama / arayüz | #24 Aracı: araya bir katman koy |
| `:asenkron_kuyruk` | Asenkron kuyruk | #20 Yararlı eylemin sürekliliği: işi bekletmeden akıt |
| `:parcalama` | Modüllere bölme | #1 Parçalama: sistemi bağımsız modüllere ayır |
| `:other` | Hiçbiri / diğer | — |

---

## 7. Örnek Terminal Çıktısı (Gerçek Çalıştırma)

Aşağıdaki karne çıktısı, **Gemini Decision 1** ile canlı API çağrısı yapılarak alınan gerçek çalıştırma sonucudur (API anahtarı içermez):

```text
Adım 4 — Karne

=== KARNE ===
Adım 2 (Problem): Model %99 Code review darboğazı dedi (2. güçlü: %0 Hiçbiri / diğer). Sen Code review darboğazı dedin → +10 puan.
Adım 3a (Çelişki): Model %46 Mimari karmaşıklık artışı dedi (2. güçlü: %44 Geliştirme ve test süresi artışı). Sen Geliştirme ve test süresi artışı dedin → 2 ceza puanı.
Adım 3b (Çözüm): Model %87 Kademeli doğrulama dedi (2. güçlü: %7 Modüllere bölme). Sen Kademeli doğrulama dedin → +9 puan.

Adım        | Sen                              | Model (%)                       | 2. güçlü (%)                           | Puan | Ceza | Süre (ms)
------------+----------------------------------+---------------------------------+----------------------------------------+------+------+----------
2. Problem  | Code review darboğazı            | Code review darboğazı (%99)     | Hiçbiri / diğer (%0)                   |  +10 |    0 |       822
3a. Çelişki | Geliştirme ve test süresi artışı | Mimari karmaşıklık artışı (%46) | Geliştirme ve test süresi artışı (%44) |    0 |    2 |       616
3b. Çözüm   | Kademeli doğrulama               | Kademeli doğrulama (%87)        | Modüllere bölme (%7)                   |   +9 |    0 |       505

Toplam puan: +19 | Toplam ceza: 2 | Rozet: Çelişki Avcısı

⏱ Karar modeli: ort. 648 ms (en hızlı 505 ms, en yavaş 822 ms) — 3 çağrı
   Generatif LLM ile kıyas (referans): aynı türden bir karar için LLM'ler saniyeler sürer
   (ders notu: 5–11 sn; TypeSafe'in kendi iş akışı testinde GPT-5.6 Terra 10.1 sn/vaka, Jev 0.4 sn/vaka).
   Bu turda karar modeli (Gemini Decision 1), 5 sn'lik referans LLM'den yaklaşık 8 kat hızlıydı.
   (Google'ın açıkladığı Gemini Decision 1 uçtan uca gecikmesi: 150–250 ms.)
```

---

## 8. Testler

Tüm birim ve uçtan uca akış testleri ağsız (`FakeKararIstemcisi` ve `StubHttp` ile) çalışır:

```text
36 runs, 241 assertions, 0 failures, 0 errors, 0 skips
```

---

## 9. Hız Ölçüm Notu

- Her `KararIstemcisi#sec` çağrısında `Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)` ile gerçek HTTP istek süresi (`sure_ms`) ölçülür.
- Yukarıdaki canlı oturumda 3 karar çağrısı sırasıyla **822 ms**, **616 ms** ve **505 ms** (ortalama **648 ms**) sürmüştür.
- Ekrandaki generatif LLM kıyas süresi ölçülmüş değil **referans** değerdir (`Karne::LLM_REFERANS_MS = 5000.0` ms — ders notu: 5–11 sn; TypeSafe iş akışı karşılaştırması: GPT-5.6 Terra 10,1 sn/vaka, Jev 0,4 sn/vaka; kaynak: [SmartScope](https://smartscope.blog/en/blog/jev-typesafe-decision-model-cost-latency/)).
