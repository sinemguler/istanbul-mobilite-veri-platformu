bulgu(async () => {
  const gunler = (await yukle("sehir")).gunler;
  const gecis = (await yukle("istasyon_gunluk")).M4.Kadıköy;

  const hedefTarih = "2024-02-24";
  const karsilastirmaTarihleri = [
    "2024-02-10",
    "2024-02-17",
    "2024-03-02",
    "2024-03-09",
  ];

  const hedefIndex = gunler.findIndex(g => g.gun === hedefTarih);
  const hedefGecis = gecis[hedefIndex];

  const karsilastirmaGecisleri = karsilastirmaTarihleri.map(tarih => {
    const index = gunler.findIndex(g => g.gun === tarih);
    return gecis[index];
  });

  const olaganCumartesi = ortalama(karsilastirmaGecisleri);
  const artis = sayi((hedefGecis / olaganCumartesi - 1) * 100, 1);

  return {
    baslik: "Maç günü Kadıköy'de geçiş arttı",
    metin: [
      `M4 Kadıköy istasyonunda 24 Şubat 2024 Cumartesi günü ${sayi(hedefGecis)} geçiş gerçekleşti.`,
      `Bu sayı, karşılaştırılan diğer dört cumartesinin ortalamasından yüzde ${artis} daha yüksekti. Aynı gün Fenerbahçe ile Kasımpaşa arasında Ülker Stadyumu'nda oynanan maç, yoğunluğa katkıda bulunmuş olabilir.`,
    ],
    cubuk: {
      etiketler: gunler.map(g => tarih(g.gun)),
      veri: gecis,
      birim: "geçiş",
      renk: gecis.map((n, i) =>
        i === hedefIndex ? RENK.karayolu : "#c3cbe0"
      ),
      aciklama: [
        ["Maç günü", RENK.karayolu],
        ["Diğer günler", "#c3cbe0"],
      ],
    },
    not: "Ocak-Mart 2024, Kadıköy istasyonu turnike geçişleri. Maç bilgisi TFF'nin resmi maç kaydından alınmıştır.",
  };
});