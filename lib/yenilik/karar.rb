# frozen_string_literal: true

Karar = Data.define(:secim, :olasiliklar, :guven, :uyan_var_mi, :sure_ms) do
  def siralama
    olasiliklar.sort_by { |(_anahtar, olasilik)| -olasilik }
  end

  def belirsiz?(noul_esik: 0.5, guven_esik: 0.4)
    secim == :other || uyan_var_mi < noul_esik || guven < guven_esik
  end
end
