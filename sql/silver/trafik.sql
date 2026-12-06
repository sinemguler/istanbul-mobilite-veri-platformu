.pager off
-- Oturum 4 ödevi | Trafik silver tablosu: Ocak'ın backfill'i ve API'nin iki günü
-- Çalıştırma: DuckDB'de .read sql/silver/trafik.sql
-- Dosya kendi başına çalışır: kullandığı görünümü ve tabloyu kendisi tanımlar.
-- Dosya ikinci kez çalıştığında tablo değişmez: satır sayısı, araç toplamı ve snapshot sayısı aynı kalır.
-- Dosya lake.silver.trafik tablosunu silmez; tablo yoksa kurar.
-- Ödevin adımları ödev belgesinde ve oturumlar/04/OKU-BENI.md dosyasının "Ödev" bölümündedir.

-- Adım 1: API yanıtlarının tipli görünümü. veri/api/trafik_1_subat ve veri/api/trafik_2_subat klasörlerinin
-- bütün dosyalarını okur.
CREATE OR REPLACE VIEW trafik_api AS
SELECT r.DATE_TIME::TIMESTAMP AS DATE_TIME,
       r.GEOHASH,
       r.LATITUDE::DOUBLE AS LATITUDE,
       r.LONGITUDE::DOUBLE AS LONGITUDE,
       r.MINIMUM_SPEED::BIGINT AS MINIMUM_SPEED,
       r.MAXIMUM_SPEED::BIGINT AS MAXIMUM_SPEED,
       r.AVERAGE_SPEED::BIGINT AS AVERAGE_SPEED,
       r.NUMBER_OF_VEHICLES::BIGINT AS NUMBER_OF_VEHICLES,
       parse_filename(filename) AS _kaynak_dosya,
       strptime(left(parse_filename(filename), 16), '%Y-%m-%dT%H-%M') AS _cekim_zamani
FROM (SELECT unnest(result.records) AS r, filename
      FROM read_json('veri/api/trafik_*_subat/*.json', filename = true));


-- Adım 2: silver trafik tablosu. Yoksa kurulur.
CREATE TABLE IF NOT EXISTS lake.silver.trafik (
    DATE_TIME TIMESTAMP,
    GEOHASH VARCHAR,
    LATITUDE DOUBLE,
    LONGITUDE DOUBLE,
    MINIMUM_SPEED BIGINT,
    MAXIMUM_SPEED BIGINT,
    AVERAGE_SPEED BIGINT,
    NUMBER_OF_VEHICLES BIGINT,
    _kaynak_dosya VARCHAR,
    _cekim_zamani TIMESTAMP)
PARTITIONED BY (month(DATE_TIME));

-- Adım 3: Ocak'ın backfill'i. lake.bronze.trafik tablosunun Ocak satırları MERGE ile gelir.
MERGE INTO lake.silver.trafik AS target
USING (
    SELECT
        DATE_TIME,
        GEOHASH,
        LATITUDE,
        LONGITUDE,
        MINIMUM_SPEED,
        MAXIMUM_SPEED,
        AVERAGE_SPEED,
        NUMBER_OF_VEHICLES,
        _kaynak_dosya,
        _yukleme_zamani::TIMESTAMP AS _cekim_zamani
    FROM lake.bronze.trafik
    WHERE _kaynak_dosya = 'trafik_2024_01.csv.gz'
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY DATE_TIME, GEOHASH
        ORDER BY _cekim_zamani DESC
    ) = 1
) AS source
ON target.DATE_TIME = source.DATE_TIME
AND target.GEOHASH = source.GEOHASH

WHEN MATCHED AND source._cekim_zamani > target._cekim_zamani THEN
    UPDATE SET
        LATITUDE = source.LATITUDE,
        LONGITUDE = source.LONGITUDE,
        MINIMUM_SPEED = source.MINIMUM_SPEED,
        MAXIMUM_SPEED = source.MAXIMUM_SPEED,
        AVERAGE_SPEED = source.AVERAGE_SPEED,
        NUMBER_OF_VEHICLES = source.NUMBER_OF_VEHICLES,
        _kaynak_dosya = source._kaynak_dosya,
        _cekim_zamani = source._cekim_zamani

WHEN NOT MATCHED THEN
    INSERT (
        DATE_TIME,
        GEOHASH,
        LATITUDE,
        LONGITUDE,
        MINIMUM_SPEED,
        MAXIMUM_SPEED,
        AVERAGE_SPEED,
        NUMBER_OF_VEHICLES,
        _kaynak_dosya,
        _cekim_zamani
    )
    VALUES (
        source.DATE_TIME,
        source.GEOHASH,
        source.LATITUDE,
        source.LONGITUDE,
        source.MINIMUM_SPEED,
        source.MAXIMUM_SPEED,
        source.AVERAGE_SPEED,
        source.NUMBER_OF_VEHICLES,
        source._kaynak_dosya,
        source._cekim_zamani
    );

-- Adım 4: API kayıtları MERGE ile gelir.
MERGE INTO lake.silver.trafik AS target
USING (
    SELECT *
    FROM trafik_api
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY DATE_TIME, GEOHASH
        ORDER BY _cekim_zamani DESC
    ) = 1
) AS source
ON target.DATE_TIME = source.DATE_TIME
AND target.GEOHASH = source.GEOHASH

WHEN MATCHED AND source._cekim_zamani > target._cekim_zamani THEN
    UPDATE SET
        LATITUDE = source.LATITUDE,
        LONGITUDE = source.LONGITUDE,
        MINIMUM_SPEED = source.MINIMUM_SPEED,
        MAXIMUM_SPEED = source.MAXIMUM_SPEED,
        AVERAGE_SPEED = source.AVERAGE_SPEED,
        NUMBER_OF_VEHICLES = source.NUMBER_OF_VEHICLES,
        _kaynak_dosya = source._kaynak_dosya,
        _cekim_zamani = source._cekim_zamani

WHEN NOT MATCHED THEN
    INSERT (
        DATE_TIME,
        GEOHASH,
        LATITUDE,
        LONGITUDE,
        MINIMUM_SPEED,
        MAXIMUM_SPEED,
        AVERAGE_SPEED,
        NUMBER_OF_VEHICLES,
        _kaynak_dosya,
        _cekim_zamani
    )
    VALUES (
        source.DATE_TIME,
        source.GEOHASH,
        source.LATITUDE,
        source.LONGITUDE,
        source.MINIMUM_SPEED,
        source.MAXIMUM_SPEED,
        source.AVERAGE_SPEED,
        source.NUMBER_OF_VEHICLES,
        source._kaynak_dosya,
        source._cekim_zamani
    );

-- Adım 5: kontrol. Güne göre satır ve araç sayısı.
SELECT
    CASE
        WHEN DATE_TIME < TIMESTAMP '2024-02-01 00:00:00' THEN 'Ocak'
        ELSE day(DATE_TIME) || ' Şubat'
    END AS donem,
    COUNT(*) AS satir_sayisi,
    SUM(NUMBER_OF_VEHICLES) AS arac_toplami
FROM lake.silver.trafik
WHERE DATE_TIME >= TIMESTAMP '2024-01-01 00:00:00'
  AND DATE_TIME < TIMESTAMP '2024-02-03 00:00:00'
GROUP BY ALL
ORDER BY MIN(DATE_TIME);

SELECT COUNT(*) AS snapshot_sayisi
FROM iceberg_snapshots('lake.silver.trafik');

--İleri Görev:
SELECT
    _cekim_zamani,
    DATE_TIME,
    GEOHASH,
    COUNT(*) AS tekrar_sayisi
FROM trafik_api
WHERE _cekim_zamani = TIMESTAMP '2024-02-03 01:10:00'
GROUP BY ALL
HAVING COUNT(*) > 1
ORDER BY DATE_TIME;

WITH mukerrer_kayitlar AS (
    SELECT
        DATE_TIME,
        GEOHASH
    FROM trafik_api
    WHERE _cekim_zamani = TIMESTAMP '2024-02-03 01:10:00'
    GROUP BY DATE_TIME, GEOHASH
    HAVING COUNT(*) > 1
)
SELECT
    t.DATE_TIME,
    t.GEOHASH,
    t._kaynak_dosya
FROM trafik_api t
INNER JOIN mukerrer_kayitlar m
    ON t.DATE_TIME = m.DATE_TIME
    AND t.GEOHASH = m.GEOHASH
WHERE t._cekim_zamani = TIMESTAMP '2024-02-03 01:10:00'
ORDER BY t.GEOHASH, t._kaynak_dosya;
