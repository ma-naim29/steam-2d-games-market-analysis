SELECT *
FROM steam_raw
;

-- Creating a new table to work on so the raw data stays safe.

CREATE TABLE steam_games_clean
LIKE steam_raw
;

INSERT INTO steam_games_clean
SELECT*
FROM steam_raw
;

-- To verify the new table has the same data as the raw data.

SELECT COUNT(*) AS raw_rows
FROM steam_raw
;

SELECT COUNT(*) AS clean_rows
FROM steam_games_clean
;

SELECT *
FROM steam_raw
LIMIT 10
;

SELECT *
FROM steam_games_clean
LIMIT 10
;

-- Even though I scaped the data myself and quite sure we don't have dupelicates STILL.
-- Lets check if theres any dupelicate rows.

SELECT 
    appid,
    COUNT(*) AS count
FROM steam_games_clean
GROUP BY appid
HAVING COUNT(*) > 1
;

-- Lets check for dupelicate names.

SELECT 
    name,
    COUNT(*) AS count
FROM steam_games_clean
GROUP BY name
HAVING COUNT(*) > 1
ORDER BY count DESC
;

-- It seems we may still have dupelicates in name "Flashback".

SELECT *
FROM steam_games_clean
WHERE name = 'Flashback'
;

-- After further investigation it seems they are different games even though they have the same name.
-- Lets try some more queries to look for dupelicates.

SELECT 
    appid,
    name,
    release_date,
    COUNT(*) AS count
FROM steam_games_clean
GROUP BY 
    appid,
    name,
    release_date
HAVING COUNT(*) > 1
;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT appid) AS unique_appids
FROM steam_games_clean
;

-- After further investigations i have determined there are no dupelicates.
-- I will now check the release_ date coulumn.

SELECT 
    release_date
FROM steam_games_clean
;

SELECT 
    COUNT(*) AS total_rows,
    COUNT(
        STR_TO_DATE(release_date, '%d/%m/%Y')
    ) AS valid_dates
FROM steam_games_clean
;

-- It seems we have 4362 out of 4395 release_date cells correct.
-- Lets try to figure out what is wrong with the rest.

SELECT 
    appid,
    name,
    release_date
FROM steam_games_clean
WHERE STR_TO_DATE(release_date, '%d/%m/%Y') IS NULL
;

-- It seems they are just different localization.
-- Lets fix that.

ALTER TABLE steam_games_clean
ADD COLUMN release_date_clean DATE
;

SELECT *
FROM steam_games_clean
;

UPDATE steam_games_clean
SET release_date_clean =
    CASE
        WHEN release_date REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'
            THEN STR_TO_DATE(release_date, '%d/%m/%Y')

        WHEN release_date REGEXP '^[A-Za-z]{3} [0-9]{1,2}, [0-9]{4}$'
            THEN STR_TO_DATE(release_date, '%b %e, %Y')

        ELSE NULL
END
;

-- Lets check if they are now fixed.

SELECT
    appid,
    name,
    release_date
FROM 
	steam_games_clean
WHERE release_date_clean IS NULL
;

-- It seem there are 2 date values that are still wrong.
-- Lets fix them manually.
-- Lets also search on web to get the correct release dates.

UPDATE steam_games_clean
SET release_date_clean = '2019-11-11'
WHERE appid = 952540;

UPDATE steam_games_clean
SET release_date_clean = '2025-06-04'
WHERE appid = 1671210;

-- Now lets see if they are fixed.

SELECT
    appid,
    name,
    release_date,
    release_date_clean
FROM 
	steam_games_clean
WHERE release_date_clean IS NULL
;

-- It seems there isn't and "bad" dates now, lets make sure we have dates for each rows.

SELECT
    COUNT(*) AS total_games,
    COUNT(release_date_clean) AS valid_dates
FROM steam_games_clean
;

-- Now i'd like to look at the prices column.
-- It seems theres something wrong with the price column, lets try to figure out whats going on.

SELECT
    SUM(price = 'TRUE') AS price_true,
    SUM(price = 'FALSE') AS price_false,
    SUM(is_free = 'Free') AS free_games,
    COUNT(*) AS total_games
FROM 
	steam_games_raw
;

-- I may have made a mistake during on of the prior steps before SQL, the price column is all false,
-- and the 'is_free' column has the price plus the free status,
-- I will now try to fix this.

ALTER TABLE steam_games_clean
ADD COLUMN price_clean DECIMAL(10,2),
ADD COLUMN currency VARCHAR(10),
ADD COLUMN is_free_clean VARCHAR(5)
;

UPDATE steam_games_clean
SET is_free_clean =
    CASE
        WHEN UPPER(TRIM(price)) = 'TRUE' THEN TRUE
        WHEN UPPER(TRIM(price)) = 'FALSE' THEN FALSE
        ELSE NULL
    END
;

UPDATE steam_games_clean
SET is_free_clean =
    CASE
        WHEN TRIM(is_free) = 'Free' THEN TRUE
        ELSE FALSE
    END
;

SELECT 
	is_free_clean
FROM 
	steam_games_clean
GROUP BY is_free_clean
;

-- I have created a is_free_clean column that says TRUE for free games and FALSE for paid games.
-- I will now fix the prices column, it will contain the price and 0.00 value for free games.

UPDATE steam_games_clean
SET price_clean = 0.00,
    currency = NULL
WHERE is_free_clean = 'TRUE'
;

-- I will separate the numbers and the currency tags such as USD,CAD so we can convert the prices later if needed.

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(
            REPLACE(TRIM(is_free), '$', ''),
            ' USD', ''
        ) AS DECIMAL(10,2)
    ),
    currency = 'USD'
WHERE is_free_clean = 'FALSE'
  AND TRIM(is_free) LIKE '$% USD'
;

SELECT name, is_free, price_clean, currency
FROM steam_games_clean
LIMIT 20
;

SELECT
	is_free, 
    COUNT(*) AS count
FROM 
	steam_games_clean
WHERE price_clean IS NULL
GROUP BY is_free
ORDER BY count DESC
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), '$', '')
        AS DECIMAL(10,2)
    ),
    currency = 'USD'
WHERE price_clean IS NULL
  AND TRIM(is_free) REGEXP '^\\$[0-9]+\\.[0-9]{2}$'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'CDN$ ', '')
        AS DECIMAL(10,2)
    ),
    currency = 'CAD'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'CDN$ %'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(
            REPLACE(TRIM(is_free), 'â‚¬', ''),
            ',',
            '.'
        ) AS DECIMAL(10,2)
    ),
    currency = 'EUR'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE '%â‚¬'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(REPLACE(TRIM(is_free), 'R$ ', ''), ',', '.')
        AS DECIMAL(10,2)
    ),
    currency = 'BRL'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'R$ %'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'A$ ', '')
        AS DECIMAL(10,2)
    ),
    currency = 'AUD'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'A$ %'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'NZ$ ', '')
        AS DECIMAL(10,2)
    ),
    currency = 'NZD'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'NZ$ %'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(
            REPLACE(TRIM(is_free), 'Â¥ ', ''),
            ',',
            ''
        ) AS DECIMAL(10,2)
    ),
    currency = 'JPY'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'Â¥%'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'Â£', '')
        AS DECIMAL(10,2)
    ),
    currency = 'GBP'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'Â£%'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(
            REPLACE(TRIM(is_free), ' zÅ‚', ''),
            ',',
            '.'
        ) AS DECIMAL(10,2)
    ),
    currency = 'PLN'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE '%zÅ‚'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'CLP$ ', '')
        AS DECIMAL(10,2)
    ),
    currency = 'CLP'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'CLP$%'
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'à¸¿', '')
        AS DECIMAL(10,2)
    ),
    currency = 'THB'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'à¸¿%'
;

UPDATE steam_games_clean
SET price_clean = 445000.00,
    currency = 'VND'
WHERE price_clean IS NULL
  AND TRIM(is_free) = '445.000â‚«'
;

SELECT
    currency,
    COUNT(*) AS games
FROM 
	steam_games_clean
WHERE price_clean IS NOT NULL
GROUP BY currency
ORDER BY games DESC;

-- Lets see if everything is now in order.

SELECT
    COUNT(*) AS total_games,
    SUM(is_free_clean = 'TRUE') AS free_games,
    SUM(is_free_clean = 'FALSE') AS paid_games,
    COUNT(price_clean) AS games_with_price
FROM 
	steam_games_clean
;

-- Some values are still missing

SELECT
    appid,
    name,
    is_free,
    is_free_clean,
    price_clean,
    currency
FROM 
	steam_games_clean
WHERE price_clean IS NULL
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(
            REPLACE(TRIM(is_free), 'COL$ ', ''),
            '.',
            ''
        ) AS DECIMAL(10,2)
    ),
    currency = 'COP'
WHERE appid = 1967260
;

UPDATE steam_games_clean
SET price_clean = CAST(
        REPLACE(TRIM(is_free), 'S$', '')
        AS DECIMAL(10,2)
    ),
    currency = 'SGD'
WHERE price_clean IS NULL
  AND TRIM(is_free) LIKE 'S$%'
;

SELECT
    COUNT(*) AS total_games,
    SUM(is_free_clean = 'TRUE') AS free_games,
    SUM(is_free_clean = 'FALSE') AS paid_games,
    COUNT(price_clean) AS games_with_price
FROM steam_games_clean
;

SELECT 
	price_clean,
    currency
FROM
	steam_games_clean
		;

-- The price and currency column seem to be in order now.
-- I will now look at the name column

SELECT 
	appid, 
    name
FROM 
	steam_games_clean
WHERE name REGEXP 'â|Â|Ã|æ|å|ç|ã|ð|¿'
	;

-- I will now try to fix the incorrect names.

UPDATE steam_games_clean
SET name =
    CONVERT(
        CAST(
            CONVERT(name USING latin1)
            AS BINARY
        ) USING utf8mb4
    )
WHERE name REGEXP 'â|Â|Ã|æ|å|ç|ã|ð'
	;

-- Now i'll test if it worked

SELECT 
	appid, 
    name
FROM 
	steam_games_clean
WHERE name REGEXP 'â|Â|Ã|æ|å|ç|ã|ð|¿'
;

-- This query returns 1 name now, but after a web search i confirmed that the name is correct in its language. 

SELECT 
	appid, 
    name
FROM 
	steam_games_clean
WHERE appid IN (
    920520,
    952540,
    971160,
    976310,
    1076550,
    1167680)
;

-- The names are now correct.
-- Looking at the data, and seeing what i should do next,
-- I realized, for the analysis i want to do, the games that have not released yet don't really add any value.
-- So I'll remove the rows that are "Coming Soon, 'TRUE'" (should've done this sooner, rookie mistake)  

SELECT
    coming_soon,
    COUNT(*) AS games
FROM 
	steam_games_clean
GROUP BY coming_soon
;

SELECT 
	appid, 
	name, 
    release_date,
    release_date_clean,
    coming_soon
FROM 
	steam_games_clean
WHERE coming_soon = 'TRUE';

-- It seems some of the games are incorrectly flagged as "coming soon 'TRUE'", i will try filtering by date.

SELECT 
	appid, 
    name, 
    release_date_clean, 
    coming_soon
FROM 
	steam_games_clean
WHERE release_date_clean > CURDATE()
;

SELECT
    appid,
    name,
    release_date,
    release_date_clean,
    coming_soon
FROM steam_games_clean
ORDER BY release_date_clean DESC
LIMIT 20
;

-- Turns out theres upcoming games in this dataset, so don't have to remove any rows for now.
-- I will now look for any missing values.

SELECT
    COUNT(*) AS total_games,
    SUM(name IS NULL OR TRIM(name) = '') AS missing_name,
    SUM(release_date_clean IS NULL) AS missing_release_date,
    SUM(price_clean IS NULL) AS missing_price,
    SUM(genres IS NULL OR TRIM(genres) = '') AS missing_genres,
    SUM(categories IS NULL OR TRIM(categories) = '') AS missing_categories,
    SUM(developers IS NULL OR TRIM(developers) = '') AS missing_developers,
    SUM(publishers IS NULL OR TRIM(publishers) = '') AS missing_publishers,
    SUM(metacritic IS NULL) AS missing_metacritic,
    SUM(recommendations IS NULL) AS missing_recommendations,
    SUM(achievements IS NULL) AS missing_achievements
FROM 
	steam_games_clean
;

SELECT
    appid,
    name,
    genres,
    categories,
    developers,
    publishers
FROM 
	steam_games_clean
WHERE genres IS NULL OR TRIM(genres) = ''
   OR categories IS NULL OR TRIM(categories) = ''
   OR developers IS NULL OR TRIM(developers) = ''
   OR publishers IS NULL OR TRIM(publishers) = ''
;

-- Some of these have wrong or corrupted encodings, i will now fix those.

UPDATE steam_games_clean
SET developers =
    CONVERT(
        CAST(
            CONVERT(developers USING latin1)
            AS BINARY
        ) USING utf8mb4
    )
WHERE developers REGEXP 'â|Â|Ã|æ|å|ç|ã|ð'
;

UPDATE steam_games_clean
SET publishers =
    CONVERT(
        CAST(
            CONVERT(publishers USING latin1)
            AS BINARY
        ) USING utf8mb4
    )
WHERE publishers REGEXP 'â|Â|Ã|æ|å|ç|ã|ð'
;

UPDATE steam_games_clean
SET supported_languages =
    CONVERT(
        CAST(
            CONVERT(supported_languages USING latin1)
            AS BINARY
        ) USING utf8mb4
    )
WHERE supported_languages REGEXP 'â|Â|Ã|æ|å|ç|ã|ð'
;

UPDATE steam_games_clean
SET genres =
    CONVERT(
        CAST(CONVERT(genres USING latin1) AS BINARY)
        USING utf8mb4
    )
WHERE genres REGEXP 'â|Â|Ã|æ|å|ç|ã|ð'
;

UPDATE steam_games_clean
SET short_description =
    CONVERT(
        CAST(CONVERT(short_description USING latin1) AS BINARY)
        USING utf8mb4
    )
WHERE short_description REGEXP 'â|Â|Ã|æ|å|ç|ã|ð'
;

-- Everything seems readable now.
-- Time to handle the missing values

SELECT
    SUM(genres IS NULL OR TRIM(genres) = '') AS missing_genres,
    SUM(categories IS NULL OR TRIM(categories) = '') AS missing_categories,
    SUM(developers IS NULL OR TRIM(developers) = '') AS missing_developers,
    SUM(publishers IS NULL OR TRIM(publishers) = '') AS missing_publishers
FROM steam_games_clean;

-- There are some missing values, i'll target the 'genres' and 'categories'.

SELECT
    appid,
    name,
    genres,
    categories
FROM steam_games_clean
LIMIT 20;

SELECT
    appid,
    name,
    genres,
    categories,
    developers,
    publishers
FROM steam_games_clean
WHERE genres IS NULL OR genres = ''
   OR categories IS NULL OR categories = ''
   OR developers IS NULL OR developers = ''
   OR publishers IS NULL OR publishers = ''
;

-- I tried searching on ther web to fill in the blanks, but i couldn't find any reliable information.
-- Hopefully these missing value wont hinder our analysis.
   
-- Now i will prepare the data for Analisis