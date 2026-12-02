# frozen_string_literal: true

module Katalog
  module_function

  PROBLEMLER = {
    yavaslik: {
      etiket: "Performans / yavaşlık",
      aciklama: "Uygulama yavaş yanıt veriyor, gecikme yüksek."
    }.freeze,
    code_review_darbogazi: {
      etiket: "Code review darboğazı",
      aciklama: "Üretilen kod (ör. AI ile) inceleme kapasitesini aşıyor."
    }.freeze,
    olceklenebilirlik: {
      etiket: "Ölçeklenebilirlik",
      aciklama: "Kullanıcı veya yük artınca sistem dayanmıyor."
    }.freeze,
    teknik_borc: {
      etiket: "Teknik borç",
      aciklama: "Kod karmaşık, değişiklik yapmak yavaş ve riskli."
    }.freeze,
    guvenilirlik: {
      etiket: "Güvenilirlik / hata oranı",
      aciklama: "Üretimde sık hata, kesinti veya regresyon yaşanıyor."
    }.freeze,
    other: {
      etiket: "Hiçbiri / diğer",
      aciklama: "Yukarıdaki seçeneklerin hiçbiri bu niyete uymuyor."
    }.freeze
  }.freeze

  CELISKILER = {
    bellek_artisi: {
      etiket: "Bellek tüketimi artışı",
      aciklama: "Çözüm uygulanırken RAM kullanımı ve kaynak maliyeti yükselir."
    }.freeze,
    karmasiklik_artisi: {
      etiket: "Mimari karmaşıklık artışı",
      aciklama: "Kod tabanını anlamak, bakımını yapmak ve hata ayıklamak zorlaşır."
    }.freeze,
    dis_bagimlilik: {
      etiket: "Dış bağımlılık riski",
      aciklama: "Harici servis, ağ veya ek altyapı bileşenlerine bağımlılık artar."
    }.freeze,
    tutarlilik_kaybi: {
      etiket: "Veri tutarlılığı kaybı",
      aciklama: "Bayat veri, yarış durumu veya nihai tutarlılık sorunları doğar."
    }.freeze,
    gelistirme_suresi_artisi: {
      etiket: "Geliştirme ve test süresi artışı",
      aciklama: "Teslim hızı düşer, doğrulama veya ekip içi onay süreci uzar."
    }.freeze,
    other: {
      etiket: "Hiçbiri / diğer",
      aciklama: "Yukarıdaki çelişkilerin hiçbiri bu duruma uymuyor."
    }.freeze
  }.freeze

  COZUMLER = {
    onbellekleme: {
      etiket: "Önbellekleme",
      aciklama: "Sık okunan veya hesaplanan sonuçları önceden hazırlayıp sakla.",
      triz: "#10 Ön eylem: işi önceden yap, sonucu sakla"
    }.freeze,
    paralellestirme: {
      etiket: "Paralelleştirme",
      aciklama: "İşi bağımsız parçalara bölüp eşzamanlı çalıştır.",
      triz: "#1 Parçalama: işi bağımsız parçalara böl"
    }.freeze,
    kademeli_dogrulama: {
      etiket: "Kademeli doğrulama",
      aciklama: "Her katmana ve riske uygun otomatik kontrol kapıları koy.",
      triz: "#3 Yerel kalite: her katmana uygun kontrol"
    }.freeze,
    soyutlama: {
      etiket: "Soyutlama / arayüz",
      aciklama: "Değişken bileşenlerin arasına kararlı bir arayüz katmanı koy.",
      triz: "#24 Aracı: araya bir katman koy"
    }.freeze,
    asenkron_kuyruk: {
      etiket: "Asenkron kuyruk",
      aciklama: "Ağır işi istek yolundan çıkarıp kuyruk üzerinden sürekli akıt.",
      triz: "#20 Yararlı eylemin sürekliliği: işi bekletmeden akıt"
    }.freeze,
    parcalama: {
      etiket: "Modüllere bölme",
      aciklama: "Büyük yapıyı küçük, sınırları net ve bağımsız modüllere ayır.",
      triz: "#1 Parçalama: sistemi bağımsız modüllere ayır"
    }.freeze,
    other: {
      etiket: "Hiçbiri / diğer",
      aciklama: "Yukarıdaki çözümlerin hiçbiri bu çelişkiye uymuyor.",
      triz: "—"
    }.freeze
  }.freeze

  CELISKI_MATRISI = {
    %i[yavaslik bellek_artisi] => %i[asenkron_kuyruk paralellestirme parcalama].freeze,
    %i[yavaslik tutarlilik_kaybi] => %i[onbellekleme kademeli_dogrulama soyutlama].freeze,
    %i[yavaslik karmasiklik_artisi] => %i[onbellekleme asenkron_kuyruk soyutlama].freeze,
    %i[code_review_darbogazi gelistirme_suresi_artisi] => %i[kademeli_dogrulama parcalama soyutlama].freeze,
    %i[code_review_darbogazi karmasiklik_artisi] => %i[parcalama soyutlama kademeli_dogrulama].freeze,
    %i[code_review_darbogazi tutarlilik_kaybi] => %i[kademeli_dogrulama soyutlama parcalama].freeze,
    %i[olceklenebilirlik bellek_artisi] => %i[asenkron_kuyruk paralellestirme parcalama].freeze,
    %i[olceklenebilirlik tutarlilik_kaybi] => %i[asenkron_kuyruk kademeli_dogrulama soyutlama].freeze,
    %i[olceklenebilirlik karmasiklik_artisi] => %i[parcalama soyutlama onbellekleme].freeze,
    %i[teknik_borc gelistirme_suresi_artisi] => %i[parcalama soyutlama kademeli_dogrulama].freeze,
    %i[teknik_borc karmasiklik_artisi] => %i[soyutlama parcalama kademeli_dogrulama].freeze,
    %i[teknik_borc dis_bagimlilik] => %i[soyutlama parcalama kademeli_dogrulama].freeze,
    %i[guvenilirlik gelistirme_suresi_artisi] => %i[kademeli_dogrulama soyutlama asenkron_kuyruk].freeze,
    %i[guvenilirlik dis_bagimlilik] => %i[onbellekleme asenkron_kuyruk soyutlama].freeze,
    %i[guvenilirlik karmasiklik_artisi] => %i[kademeli_dogrulama parcalama soyutlama].freeze
  }.freeze

  GENEL_CELISKILER = (CELISKILER.keys - [:other]).freeze
  GENEL_COZUMLER = (COZUMLER.keys - [:other]).freeze

  HAZIR_SENARYOLAR = [
    "Uygulamam çok yavaş",
    "AI ile günde 10.000 satır kod üretiyoruz, code review darboğaz oldu",
    "Kullanıcı sayısı 10 kat artınca sistem çöküyor"
  ].freeze

  def celiskiler_icin(problem)
    eslesenler = CELISKI_MATRISI.keys
                                .select { |p, _c| p == problem }
                                .map { |_p, c| c }
    adaylar = eslesenler.empty? ? GENEL_CELISKILER : eslesenler
    (adaylar + [:other]).uniq
  end

  def cozumler_icin(problem, celiski)
    adaylar = CELISKI_MATRISI.fetch([problem, celiski], GENEL_COZUMLER)
    (adaylar + [:other]).uniq
  end

  # API katmanı String anahtar beklediği için dönüşüm yalnızca burada yapılır.
  def criteria(kume, adaylar = kume.keys)
    adaylar.to_h do |anahtar|
      [anahtar.to_s, kume.fetch(anahtar).fetch(:aciklama)]
    end
  end

  def etiket(kume, anahtar)
    kume.fetch(anahtar).fetch(:etiket)
  end
end
