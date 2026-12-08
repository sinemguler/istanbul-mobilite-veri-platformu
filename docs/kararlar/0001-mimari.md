# 0001 Mimari: batch, streaming ve tablo formatı

Durum: Önerildi
Tarih: 23 Kasım 2026

## Bağlam

<!-- Kararı gerektiren durum: kaynaklar, tüketiciler, gecikme ihtiyaçları ve kısıtlar. -->

## Karar

 Aylık hat raporları için batch processing kullanılacaktır. Veriler belirli bir dönem boyunca biriktirilecek ve ay kapanışından sonra toplu olarak işlenecektir.
 Geçiş olayları için streaming processing kullanılacaktır.Durak yoğunluğu takibi ve alarm üretimi için kullanılacaktır.

<!-- Seçilen yol, tek cümleyle: batch ve streaming bileşenleri, tablo formatı ve katalog. -->

## Gerekçe

Aylık raporlama ihtiyacında sonuçların ay sonunda üretilmesi yeterlidir.
Durak yoğunluğu takibinde ise güncel verilere ihtiyaç vardır. Alarmın zamanında üretilebilmesi için verilerin sürekli takip edilmesi ve geldikçe işlenmesi gerekir.

<!-- Ölçülebilir ihtiyaçlar ve elenen seçenekler. -->

## Sonuçlar

<!-- Kararın getirdiği iş, maliyet ve risk. -->
