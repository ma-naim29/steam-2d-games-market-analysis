supply_chain-- I think creating a new table for analisis will be better.

CREATE TABLE games_analysis AS
SELECT *
FROM steam_games_clean;

SELECT *
FROM 
	games_analysis
;

-- I will add some more columns that will possibly help with my analysis.

ALTER TABLE games_analysis
ADD COLUMN release_year INT,
ADD COLUMN release_month INT,
ADD COLUMN release_month_name VARCHAR(15),
ADD COLUMN price_category VARCHAR(30);

-- I will also drop some of the columns that no longer add any value to my data.

ALTER TABLE games_analysis
DROP COLUMN release_date,
DROP COLUMN price,
DROP COLUMN is_free,
DROP COLUMN coming_soon;

SELECT *
FROM 
	games_analysis
;

-- I will add data to the newly added columns.

UPDATE games_analysis
SET release_year = YEAR(release_date_clean);

UPDATE games_analysis
SET release_month = MONTH(release_date_clean);

UPDATE games_analysis
SET release_month_name = MONTHNAME(release_date_clean);

SELECT 
	*
FROM 
	games_analysis
LIMIT 20;

-- To make my analysis a little easier, i will drop all games that isn't free, or has any other currency other than USD.

SELECT 
	COUNT(*) AS rows_to_remove
FROM 
	games_analysis
WHERE currency IS NOT NULL
AND currency <> 'USD'
;
  
DELETE FROM games_analysis
WHERE currency IS NOT NULL
AND currency <> 'USD';
  
SELECT
    currency,
    COUNT(*) AS game_count
FROM 
	games_analysis
GROUP BY currency
;

ALTER TABLE games_analysis
DROP COLUMN price_usd;

UPDATE games_analysis
SET price_category =
    CASE
        WHEN is_free_clean = 'TRUE' THEN 'Free'
        WHEN price_clean < 5 THEN 'Under $5'
        WHEN price_clean < 10 THEN '$5-$9.99'
        WHEN price_clean < 20 THEN '$10-$19.99'
        WHEN price_clean < 30 THEN '$20-$29.99'
        WHEN price_clean < 40 THEN '$30-$39.99'
        WHEN price_clean < 50 THEN '$40-$49.99'
        ELSE '$50+'
    END;

ALTER TABLE games_analysis
ADD COLUMN recommendations_category VARCHAR(30);

UPDATE games_analysis
SET recommendations_category =
	CASE 
		WHEN recommendations < 100 THEN '50-99'
        WHEN recommendations < 500 THEN '100-499'
        WHEN recommendations < 1000 THEN '500-999'
        WHEN recommendations < 5000 THEN '1K-4.9K'
        WHEN recommendations < 10000 THEN '5K-9.9K'
        WHEN recommendations < 50000 THEN '10K-49.9K'
        WHEN recommendations < 100000 THEN '50K-99.9K'
        ELSE '100K+' 
	END;

-- I think this data is now prepared for analysis.