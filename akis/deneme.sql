-- Deneme dosyası | İleri görevlerin sorgularını buraya yapıştırıp çalıştırın:
-- bash oturumlar/07/akis.sh akis/deneme.sql

SELECT turnike, olay_id, min(zaman) AS zaman, count(*) AS kac
FROM gecisler
GROUP BY turnike, olay_id
HAVING count(*) > 1;