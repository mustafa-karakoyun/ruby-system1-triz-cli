# frozen_string_literal: true

class FakeKararIstemcisi
  attr_reader :cagrilar

  def initialize(kararlar: [], hata: nil, saglayici_adi: "Fake Decision API")
    @kararlar = kararlar.dup
    @hata = hata
    @saglayici_adi = saglayici_adi
    @cagrilar = []
  end

  attr_reader :saglayici_adi

  def sec(soru:, durum:, adaylar:, kume:)
    @cagrilar << { soru:, durum:, adaylar:, kume: }
    raise @hata if @hata

    raise "FakeKararIstemcisi için karar kalmadı" if @kararlar.empty?

    @kararlar.shift
  end
end
