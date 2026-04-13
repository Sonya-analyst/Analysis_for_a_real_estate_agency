-- Задача 1: Время активности объявлений
-- Определим аномальные значения (выбросы) по значению перцентилей:
WITH limits AS (
    SELECT
        PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_CONT(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats
),
-- Найдём id объявлений, которые не содержат выбросы, также оставим пропущенные данные:
filtered_id AS(
    SELECT id
    FROM real_estate.flats
    WHERE
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    ),
-- Используем id объявлений (СТЕ filtered_id), которые не содержат выбросы при анализе данных
category_day AS (
    SELECT city_id, 
           id, 
           last_price::numeric/total_area AS price_metre,
           total_area,
           rooms,
           balcony,
           floor,
           CASE 
    	   WHEN days_exposition BETWEEN 1 AND 30 THEN '1-30 days'
    	   WHEN days_exposition BETWEEN 31 AND 90 THEN '31-90 days'
    	   WHEN days_exposition BETWEEN 91 AND 180 THEN '91-180 days'
    	   WHEN days_exposition>=181 THEN '181+ days'
    	   ELSE 'non category'
    END AS category_days_exposition
    FROM real_estate.advertisement
    JOIN real_estate.flats USING(id)
    JOIN filtered_id USING(id)
    JOIN real_estate.type USING(type_id)
    WHERE type='город' AND EXTRACT(YEAR FROM first_day_exposition) BETWEEN 2015 AND 2018),
region_type AS (
SELECT *, 
       CASE 
	   WHEN city='Санкт-Петербург' THEN 'Санкт-Петербург'
	   ELSE 'ЛенОбл'
END AS region
FROM real_estate.city AS c
RIGHT JOIN category_day AS cd ON c.city_id=cd.city_id)
SELECT region,
       category_days_exposition,
       COUNT(id) AS all_id,
       ROUND(AVG(price_metre)::NUMERIC, 2) AS avg_price_metre,
       ROUND(AVG(total_area)::NUMERIC, 2) AS avg_total_area,
       PERCENTILE_DISC(0.5) WITHIN GROUP(ORDER BY rooms) AS mediana_rooms,
       PERCENTILE_DISC(0.5) WITHIN GROUP(ORDER BY balcony) AS mediana_balcony,
       PERCENTILE_DISC(0.5) WITHIN GROUP(ORDER BY floor) AS mediana_floor
FROM region_type 
GROUP BY region, category_days_exposition
ORDER BY region, category_days_exposition;


-- Задача 2: Сезонность объявлений
-- Определим аномальные значения (выбросы) по значению перцентилей:
WITH limits AS (
    SELECT
        PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_CONT(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats
),
-- Найдём id объявлений, которые не содержат выбросы, также оставим пропущенные данные:
filtered_id AS(
    SELECT id
    FROM real_estate.flats
    WHERE
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    ),
-- Используйем id объявлений (СТЕ filtered_id), которые не содержат выбросы при анализе данных
data_filtr AS (
SELECT id,
       first_day_exposition,
       days_exposition,
       last_price,
       total_area,
       (first_day_exposition+days_exposition*INTERVAL'1 day') AS last_day_exposition
FROM real_estate.advertisement
JOIN real_estate.flats USING(id)
JOIN real_estate.type USING(type_id)
JOIN filtered_id USING(id)
WHERE type ='город' AND EXTRACT(YEAR FROM first_day_exposition) BETWEEN 2015 AND 2018),
first_exposition AS (
SELECT EXTRACT(MONTH FROM first_day_exposition) AS month_first_exposition,
       COUNT(id) AS count_id_first,
       ROUND(AVG(last_price/total_area)::numeric, 2) AS avg_price_metre_first,
       ROUND(AVG(total_area)::numeric, 2) AS avg_total_area_first
FROM data_filtr
GROUP BY month_first_exposition),
last_exposition AS (
SELECT EXTRACT(MONTH FROM last_day_exposition) AS month_last_exposition,
       COUNT(id) AS count_id_last,
       ROUND(AVG(last_price/total_area)::numeric, 2) AS avg_price_metre_last,
       ROUND(AVG(total_area)::numeric, 2) AS avg_total_area_last
FROM data_filtr
WHERE EXTRACT(YEAR FROM last_day_exposition) BETWEEN 2015 AND 2018
GROUP BY month_last_exposition)
SELECT COALESCE(month_first_exposition, month_last_exposition) AS all_month,
       count_id_first,
       avg_price_metre_first,
       avg_total_area_first,
       count_id_last,
       avg_price_metre_last,
       avg_total_area_last
FROM first_exposition AS f 
FULL JOIN last_exposition AS l ON f.month_first_exposition=l.month_last_exposition
ORDER BY all_month;
    
    
    
    
    
    
    
    
    