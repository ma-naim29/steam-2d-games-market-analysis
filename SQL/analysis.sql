SELECT 
	count(price_clean),
    price_category
FROM 
	games_analysis
GROUP BY price_category
ORDER BY price_category DESC
;

-- top price_catagories are under 5 USD followed by 5 to 9.99 USD. So most games are under 10 USD. 
-- And there are only 3 games that cost 50+ USD.



-- Q1: How is popularity distributed across 2D games, and how concentrated is the market among a small number of highly popular games?

SELECT
	COUNT(appid) AS number_of_games,
	recommendations_category
FROM games_analysis
GROUP BY recommendations_category
;

select *
from games_analysis
where recommendations_category = '100K+'
ORDER BY recommendations
;

-- After applying simple statistics i can see almost 92% of the game has less than 5000 reviews,
-- 3.91% of the games have 5000 to 9999 reviews,
-- 3.32% of the games have 10000 to 49999 reviews,
-- and the games with 50000 to 99999 and 100000+ reviews are equal in percentage. 0.39% and 0.39% for both.  



WITH ranked AS (
    SELECT
        CAST(recommendations AS UNSIGNED) AS recommendations,
        PERCENT_RANK() OVER (
            ORDER BY CAST(recommendations AS UNSIGNED)
        ) AS percentile
    FROM games_analysis
    WHERE recommendations IS NOT NULL
      AND recommendations <> ''
)
SELECT
    recommendations,
    percentile
FROM ranked
WHERE percentile >= 0.99
ORDER BY percentile
LIMIT 1
;

-- The 99th percentile cutoff is 40,046 recommendations, which will define a "hit" game.

SELECT 
	COUNT(*) AS hit_games
FROM 
	games_analysis
WHERE recommendations >= 40046
;

-- there are a total of 43 games that i would define as 'HIT'. 

ALTER TABLE games_analysis
ADD COLUMN is_hit TINYINT;

UPDATE games_analysis
SET is_hit =
    CASE
        WHEN recommendations >= 40046 THEN 1
        ELSE 0
    END;
    
SELECT
	count(is_hit) 
    from 
		games_analysis
where is_hit = 1
;



-- Q2: Which game genres have the highest hit rates, and are some genres more likely to produce highly popular games?
-- I can see the genres column has all the genres for a game clustered together in one cell, 
-- To make our analysis more accurate i should make a new table for genres.

CREATE TABLE game_genres AS
SELECT
    g.appid,
    TRIM(j.genre) AS genre
FROM games_analysis g
JOIN JSON_TABLE(
    CONCAT(
        '["',
        REPLACE(g.genres, ', ', '","'),
        '"]'
    ),
    '$[*]' COLUMNS (
        genre VARCHAR(100) PATH '$'
    )
) j
WHERE g.genres IS NOT NULL
  AND g.genres <> '';

SELECT * 
FROM 
	game_genres
;

SELECT
    genre,
    COUNT(*) AS game_count
FROM 
	game_genres
GROUP BY genre
ORDER BY game_count DESC
;

SELECT
    gg.genre,
    COUNT(*) AS total_games,
    SUM(ga.is_hit) AS hit_games,
    ROUND(
        SUM(ga.is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent
FROM game_genres gg
JOIN games_analysis ga
    ON gg.appid = ga.appid
WHERE gg.genre NOT IN (
    'Early Access',
    'Free To Play',
    'Design & Illustration',
    'Utilities',
    'Game Development',
    'Education',
    'Animation & Modeling',
    'Web Publishing',
    'Violent',
    'Video Production',
    'Gore',
    'Software Training'
)
GROUP BY gg.genre
HAVING COUNT(*) >= 30
ORDER BY hit_rate_percent DESC
;


-- Based on the output i can see, games with genre "action" has the highest hit percent at 1.66%, 
-- I also observed that, "indie games" while they have a lower percentage than "action" genre at 1.08%, 
-- the total game count is more than 2X compared to the games with genre "action" so the hit game count is higher.

-- Determine which genres make up the largest share of all top 1% hit games.

SELECT
    gg.genre,
    COUNT(*) AS hit_games,
    ROUND(
        COUNT(*) / (
            SELECT COUNT(*)
            FROM games_analysis
            WHERE is_hit = 1
        ) * 100,
        2
    ) AS share_of_hits_percent
FROM game_genres gg
JOIN games_analysis ga
    ON gg.appid = ga.appid
WHERE ga.is_hit = 1
  AND gg.genre NOT IN (
      'Early Access',
      'Free To Play',
      'Design & Illustration',
      'Utilities',
      'Game Development',
      'Education',
      'Animation & Modeling',
      'Web Publishing',
      'Violent',
      'Video Production',
      'Gore',
      'Software Training'
  )
GROUP BY gg.genre
ORDER BY hit_games DESC
;

-- While hit rate shows how likely a genre is to produce a hit,
-- this shows which genres contribute the most to the total number of hit games.

-- Q3: How has the hit rate of 2D Steam games changed from year to year?
-- Lets see how many games in total and "hit" games are there are in each year.

SELECT 
	release_year,
	COUNT(appid) AS total_games_in_the_year,
    SUM(is_hit) AS  hit_games_in_the_year
    
FROM 
	games_analysis
GROUP BY release_year
;

-- At a glance i can see the data for 2026 is incorrect, so i'll exclude the games released in 2026 from the analysis for now.

-- Compare yearly hit rates to identify changes in 2D game success over time.

SELECT
    release_year,
    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,
    ROUND(SUM(is_hit) / COUNT(*) * 100, 2) AS hit_rate_percent
FROM games_analysis
WHERE release_year < 2026
GROUP BY release_year
ORDER BY release_year
;

-- Indie games appear in the largest share of top 1% hit games, followed by Action and Adventure.
-- (but i also realise indie really isnt a genre, it just means solo dev, or small dev team.)
-- This reflects genre representation among successful games, rather than the likelihood of a game becoming a hit.
-- Indie is the most represented market classification among the top hit games.
-- The yearly hit rate fluctuates over time. 
-- 2018 is the year when we had the most amount of hit games.



-- Q4: What characteristics are common among the most successful 2D games?

SELECT
    COUNT(*) AS hit_games,
    ROUND(AVG(price_clean), 2) AS avg_price,
    ROUND(AVG(achievements), 2) AS avg_achievements,
    ROUND(AVG(dlc_count), 2) AS avg_dlc_count
FROM games_analysis
WHERE is_hit = 1
;

-- An average hit game is under 10$ USD, and have 5 or more DLCs.
-- This suggests that DLC availability may be associated with higher popularity.



-- Lets identify which actual game genres are most commonly represented among the top 1% hit games.

SELECT
    gg.genre,
    COUNT(*) AS hit_games
FROM game_genres gg
JOIN games_analysis ga
    ON gg.appid = ga.appid
WHERE ga.is_hit = 1
  AND gg.genre NOT IN (
      'Indie',
      'Early Access',
      'Free To Play',
      'Design & Illustration',
      'Utilities',
      'Game Development',
      'Education',
      'Animation & Modeling',
      'Web Publishing',
      'Violent',
      'Video Production',
      'Gore',
      'Software Training'
  )
GROUP BY gg.genre
ORDER BY hit_games DESC
;

-- Action and Adventure are the most represented genres among the hit games,
-- While Casual, Simulation, RPG, and Strategy also appear frequently.


-- Compare platform availability among the top 1% hit games.

SELECT
    SUM(CASE WHEN windows = 'true' THEN 1 ELSE 0 END) AS windows_games,
    SUM(CASE WHEN mac = 'true' THEN 1 ELSE 0 END) AS mac_games,
    SUM(CASE WHEN linux = 'true' THEN 1 ELSE 0 END) AS linux_games
FROM games_analysis
WHERE is_hit = 1
;

-- We can see all the hit games are available on windows as ususal,
-- 24 of them are available in mac, 
-- and only 11 of them are available for linux.
-- but this isn't really an accurate representation, 
-- since linux gaming is only now becoming popular thanks to steam deck and steamOS which are linux based.

-- I'll try to figure out whether Linux support is more common among hit games
-- after the release of Steam Deck launched in 2022.

-- Compare platform availability among top 1% hit games released from 2022 onward,
-- reflecting the period after the Steam Deck launch.

SELECT
    SUM(CASE WHEN windows = 'true' THEN 1 ELSE 0 END) AS windows_games,
    SUM(CASE WHEN mac = 'true' THEN 1 ELSE 0 END) AS mac_games,
    SUM(CASE WHEN linux = 'true' THEN 1 ELSE 0 END) AS linux_games
FROM games_analysis
WHERE is_hit = 1
  AND release_year >= 2023
  AND release_year < 2026
;

-- The sample is too small to draw a conclusion,
-- I'll try to see if games in general are more availabe on linux not just the hits.

-- Compare platform availability across all 2D games released from 2023 onward.

SELECT
    COUNT(*) AS total_games,
    SUM(CASE WHEN windows = 'true' THEN 1 ELSE 0 END) AS windows_games,
    SUM(CASE WHEN mac = 'true' THEN 1 ELSE 0 END) AS mac_games,
    SUM(CASE WHEN linux = 'true' THEN 1 ELSE 0 END) AS linux_games,
    SUM(CASE WHEN linux = 'true' THEN 1 ELSE 0 END) / COUNT(*) * 100 AS linux_percent
FROM games_analysis
;

SELECT
    COUNT(*) AS total_games,
    SUM(CASE WHEN windows = 'true' THEN 1 ELSE 0 END) AS windows_games,
    SUM(CASE WHEN mac = 'true' THEN 1 ELSE 0 END) AS mac_games,
    SUM(CASE WHEN linux = 'true' THEN 1 ELSE 0 END) AS linux_games,
    SUM(CASE WHEN linux = 'true' THEN 1 ELSE 0 END) / COUNT(*) * 100 AS linux_percent
FROM games_analysis
WHERE release_year >= 2023
  AND release_year < 2026
;


-- linux support among all games are 22.07%, 
-- while linux support for games released after 2023 are 17.5%.
-- This suggests a downward trend in Linux availability among more recent releases.



-- Q5: What price range is associated with higher popularity among 2D Steam games?

-- I'll compare popularity across different price ranges
-- to see whether some price categories are associated with a higher chance of becoming a hit.

SELECT
    price_category,
    COUNT(*) AS total_games,
    ROUND(AVG(CAST(recommendations AS UNSIGNED)), 0) AS avg_recommendations,
    SUM(is_hit) AS hit_games,
    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent
FROM games_analysis
GROUP BY price_category
ORDER BY hit_rate_percent DESC
;

-- Higher priced games generally show higher hit rates than lower priced games.
-- The $30-$39.99 USD category has the highest hit rate at 9.09%,
-- but it contains only 22 games and 2 hits, so the result should be treated cautiously.
-- The $10-$19.99 USD and $20-$29.99 USD categories also have higher hit rates than games priced below $10 USD.
-- but in hit games count there are more hit games priced below 10$ USD



-- Q6: Which genre and price combinations are associated with higher hit rates?

-- Lets compare hit rates across different genre and price combinations
-- and try to figure out if certain pricing strategies are associated with higher success
-- within specific game genres.

SELECT
    gg.genre,
    ga.price_category,
    COUNT(*) AS total_games,
    SUM(ga.is_hit) AS hit_games,
    ROUND(
        SUM(ga.is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent
FROM game_genres gg
JOIN games_analysis ga
    ON gg.appid = ga.appid
WHERE gg.genre NOT IN (
    'Early Access',
    'Free To Play',
    'Design & Illustration',
    'Utilities',
    'Game Development',
    'Education',
    'Animation & Modeling',
    'Web Publishing',
    'Violent',
    'Video Production',
    'Gore',
    'Software Training'
)
GROUP BY
    gg.genre,
    ga.price_category
ORDER BY
    hit_rate_percent DESC
;

-- The $10-$19.99 price range shows relatively high hit rates across several major genres,
-- including Strategy, Indie, Casual, Action, Adventure, and RPG.
-- This suggests that mid-priced games may have a stronger association with reaching the top 1%
-- than lower-priced games across several genres.
-- but we can't rule it as causation just yet.



-- Q7: Are free games more or less likely to become hits than paid games?

SELECT
    CASE
        WHEN is_free_clean = 'true' THEN 'Free'
        ELSE 'Paid'
    END AS pricing_model,
    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,
    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,
    ROUND(
        AVG(CAST(recommendations AS UNSIGNED)),
        0
    ) AS avg_recommendations
FROM games_analysis
GROUP BY pricing_model
ORDER BY hit_rate_percent DESC
;

-- The paid games have 1.02% hit rate, while none of the free games are hit in this dataset.



-- Q8: Which Steam features are associated with higher popularity among 2D games?

SELECT
    CASE
        WHEN CAST(dlc_count AS UNSIGNED) > 0 THEN 'With DLC'
        ELSE 'No DLC'
    END AS dlc_status,
    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,
    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,
    ROUND(
        AVG(CAST(recommendations AS UNSIGNED)),
        0
    ) AS avg_recommendations
FROM games_analysis
GROUP BY dlc_status
ORDER BY hit_rate_percent DESC
;

-- It seems games with DLC have a much higher hit rate than games without DLC.
-- They also have a higher average number of recommendations (4,512 vs 1,164).
-- But we can't be certain if DLC is what causes the hit, or game was already hit before getting the DLC.

-- Lets see if categories are associated with the game being hit.
-- I think creating a new table for categories would be helpful.

CREATE TABLE game_categories AS
SELECT
    g.appid,
    TRIM(j.category) AS category
FROM games_analysis g
JOIN JSON_TABLE(
    CONCAT(
        '["',
        REPLACE(g.categories, ', ', '","'),
        '"]'
    ),
    '$[*]' COLUMNS (
        category VARCHAR(255) PATH '$'
    )
) j
WHERE g.categories IS NOT NULL
  AND g.categories <> '';


SELECT
    category,
    COUNT(*) AS game_count
FROM 
	game_categories
GROUP BY category
ORDER BY game_count DESC
;

-- Lets compare the major features to see if the certain features are associated with the game being hit.

SELECT
    gc.category,
    COUNT(*) AS total_games,
    SUM(ga.is_hit) AS hit_games,
    ROUND(
        SUM(ga.is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,
    ROUND(
        AVG(CAST(ga.recommendations AS UNSIGNED)),
        0
    ) AS avg_recommendations
FROM game_categories gc
JOIN games_analysis ga
    ON gc.appid = ga.appid
WHERE gc.category IN (
    'Steam Achievements',
    'Steam Cloud',
    'Full controller support',
    'Steam Trading Cards',
    'Multi-player',
    'Co-op',
    'Steam Workshop',
    'Steam Leaderboards',
    'Stats',
    'Online Co-op',
    'PvP',
    'Online PvP',
    'Remote Play Together',
    'Shared/Split Screen',
    'Cross-Platform Multiplayer',
    'Save Anytime',
    'Includes level editor',
    'Adjustable Difficulty'
)
GROUP BY gc.category
ORDER BY hit_rate_percent DESC
;

-- It seems Steam Workshop has the highest hit rate among the features analyzed at 3.69%,
-- followed by Online PvP (2.97%), Cross-Platform Multiplayer (2.94%), and Online Co-op (2.86%).
-- Online Co-op also has the highest average recommendations at 8,933.
-- This suggests that games with community and multiplayer-oriented features have higher chance of gaining popularity.



-- Q8(2): Do games with multiple community/multiplayer features have higher hit rates?

SELECT
    feature_count,
    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,
    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,
    ROUND(
        AVG(recommendations),
        0
    ) AS avg_recommendations
FROM (
    SELECT
        ga.appid,
        ga.is_hit,
        CAST(ga.recommendations AS UNSIGNED) AS recommendations,
        COUNT(gc.category) AS feature_count
    FROM games_analysis ga
    LEFT JOIN game_categories gc
        ON ga.appid = gc.appid
        AND gc.category IN (
            'Steam Workshop',
            'Multi-player',
            'Co-op',
            'Online Co-op',
            'PvP',
            'Online PvP',
            'Cross-Platform Multiplayer',
            'Remote Play Together',
            'Shared/Split Screen',
            'Includes level editor'
        )
    GROUP BY
        ga.appid,
        ga.is_hit,
        ga.recommendations
) AS feature_counts
GROUP BY feature_count
ORDER BY feature_count
;

-- it seems games with at least one community or multiplayer feature have a higher hit rate
-- than games with none of these features.
-- but the relationship does not increase consistently as more features there are in a game.
-- This suggests that having relevant community or multiplayer functionality may be associated
-- with higher popularity, but simply adding more features does not necessarily lead to higher popularity.



-- Q9: Do games that support more platforms tend to be more popular?

SELECT
    (windows = 'true') +
    (mac = 'true') +
    (linux = 'true') AS platform_count,

    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,

    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,

    ROUND(
        AVG(CAST(recommendations AS UNSIGNED)),
        0
    ) AS avg_recommendations

FROM games_analysis
GROUP BY platform_count
ORDER BY platform_count
;

-- It seems games that support multiple platforms have higher hit rate and average recomendation,
-- compared to games that support only 1 platform.
-- Games supporting two platforms have the highest hit rate at 1.73%,
-- while three-platform games have a slightly lower hit rate of 1.28%.
-- This suggests that broader platform availability is associated with higher popularity,
-- but supporting more platforms does not necessarily produce a higher hit rate.


SELECT
    CASE
        WHEN windows = 'true' AND mac = 'false' AND linux = 'false'
            THEN 'Windows only'
        WHEN windows = 'true' AND mac = 'true' AND linux = 'false'
            THEN 'Windows + Mac'
        WHEN windows = 'true' AND mac = 'false' AND linux = 'true'
            THEN 'Windows + Linux'
        WHEN windows = 'true' AND mac = 'true' AND linux = 'true'
            THEN 'Windows + Mac + Linux'
        ELSE 'Other'
    END AS platform_combination,

    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,

    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,

    ROUND(
        AVG(CAST(recommendations AS UNSIGNED)),
        0
    ) AS avg_recommendations

FROM games_analysis
GROUP BY platform_combination
ORDER BY hit_rate_percent DESC
;

-- It seems Windows + Mac games have the highest hit rate at 1.98%, compared with 0.69% for Windows-only games.
-- Windows + Linux games have a similar hit rate to Windows-only games at 0.63%.
-- so the relationship between platform availability and popularity seems more by Mac support than by simply supporting more platforms.



-- Q10: Is broader language support associated with higher popularity among 2D Steam games?

SELECT
    supported_languages
FROM games_analysis
WHERE supported_languages IS NOT NULL
  AND supported_languages <> ''
LIMIT 20;

-- I'll group games into language-support ranges
-- to reduce the effect of very small sample sizes
-- and identify whether broader localization is associated with popularity.

SELECT
    CASE
        WHEN language_count BETWEEN 1 AND 3 THEN '1-3 languages'
        WHEN language_count BETWEEN 4 AND 6 THEN '4-6 languages'
        WHEN language_count BETWEEN 7 AND 9 THEN '7-9 languages'
        WHEN language_count BETWEEN 10 AND 12 THEN '10-12 languages'
        WHEN language_count BETWEEN 13 AND 15 THEN '13-15 languages'
        WHEN language_count >= 16 AND language_count < 40 THEN '16+ languages'
    END AS language_group,

    COUNT(*) AS total_games,
    SUM(is_hit) AS hit_games,

    ROUND(
        SUM(is_hit) / COUNT(*) * 100,
        2
    ) AS hit_rate_percent,

    ROUND(
        AVG(CAST(recommendations AS UNSIGNED)),
        0
    ) AS avg_recommendations

FROM (
    SELECT
        appid,
        is_hit,
        recommendations,

        CASE
            WHEN supported_languages IS NULL
                 OR supported_languages = ''
            THEN 0
            ELSE
                LENGTH(
                    TRIM(
                        REGEXP_REPLACE(
                            REGEXP_REPLACE(
                                supported_languages,
                                '<[^>]*>',
                                ''
                            ),
                            '\\*',
                            ''
                        )
                    )
                )
                -
                LENGTH(
                    REPLACE(
                        TRIM(
                            REGEXP_REPLACE(
                                REGEXP_REPLACE(
                                    supported_languages,
                                    '<[^>]*>',
                                    ''
                                ),
                                '\\*',
                                ''
                            )
                        ),
                        ',',
                        ''
                    )
                ) + 1
        END AS language_count

    FROM games_analysis
) AS language_counts

WHERE language_count >= 1
  AND language_count < 40

GROUP BY language_group

ORDER BY
    MIN(language_count)
;

-- It seems more language support is associated with hit rate and average recommendation,
-- The 13-15 language group has the highest hit rate at 3.25%,
-- the 16+ group has the highest average recommendations at 8,117.



-- Q11: Which successful 2D games should I study to understand the gameplay, design, and features associated with popular games?

SELECT
    name,
    CAST(recommendations AS UNSIGNED) AS recommendations,
    genres,
    price_clean,
    dlc_count,
    windows,
    mac,
    linux,
    supported_languages
FROM games_analysis
WHERE is_hit = 1
ORDER BY CAST(recommendations AS UNSIGNED) DESC
;

-- The top 1% contains a diverse range of successful 2D games,
-- with Action and Adventure appearing frequently.
-- I'll use this list to select a few successful games to play
-- and study their gameplay, progression, mechanics, and design choices.





-- === BUSINESS RECOMMENDATIONS ===
-- Based on analysis of ~4,271 2D games from the Steam Store API
-- (released 2017–2025, excluding incomplete 2026 data)


-- Recommendation 1: Build in the Action/Adventure genre.
-- Evidence: Action has the highest hit rate among genres with 30+ games (1.66%).
-- Action and Adventure are the most represented genres among top 1% hit games.
-- Indie has more total hits, but it is a market classification, not a genre.
-- Target: 2D Action/Adventure.
-- Trade-off: Action is a crowded genre. Hit rate is still only 1.66%,
-- so this improves odds but does not guarantee success.


-- Recommendation 2: Price the game at $10–$19.99 USD.
-- Evidence: The $10–$19.99 band shows high hit rates across Strategy, Indie,
-- Casual, Action, Adventure, and RPG. The $30–$39.99 band has the highest
-- hit rate (9.09%) but only 22 games and 2 hits, so it is not reliable.
-- Games below $10 have more total hits but lower hit rates.
-- Target: $10–$19.99.
-- Trade-off: A higher price may reduce volume, while a lower price may
-- increase reach but reduce revenue per sale.


-- Recommendation 3: Launch on Windows + Mac. Skip Linux initially.
-- Evidence: All hit games support Windows. Windows + Mac games have a 1.98%
-- hit rate, compared with 0.69% for Windows-only and 0.63% for Windows + Linux.
-- Linux support is also declining among recent releases
-- (17.5% for 2023+ vs 22.07% overall).
-- Target: Windows + Mac at launch.
-- Trade-off: Mac support requires extra development effort.
-- Linux can be added later if Steam Deck demand grows.


-- Recommendation 4: Support at least 13 languages at launch.
-- Evidence: The 13–15 language group has the highest hit rate at 3.25%.
-- The 16+ group has the highest average recommendations at 8,117.
-- More language support is associated with higher hit rates.
-- Target: 13+ languages at launch.
-- Trade-off: Localization costs money and time, but the data suggests
-- it is associated with higher success.


-- Recommendation 5: Include at least one strong community or multiplayer feature.
-- Prioritize Steam Workshop or Online Co-op.
-- Evidence: Steam Workshop has the highest hit rate among features at 3.69%.
-- Online Co-op has the highest average recommendations at 8,933.
-- Online PvP (2.97%), Cross-Platform Multiplayer (2.94%), and
-- Online Co-op (2.86%) also show high hit rates.
-- Having at least one community feature is associated with higher hit rates,
-- but adding more features does not consistently increase the hit rate.
-- Target: One strong community feature — Workshop or Online Co-op.
-- Trade-off: Multiplayer features add development complexity,
-- but they are associated with higher success.


-- Recommendation 6: Plan for post-launch DLC.
-- Evidence: Games with DLC have a much higher hit rate and average
-- recommendations (4,512 vs 1,164). Causation is unclear — successful games
-- may add DLC after success rather than DLC causing success.
-- Target: Plan a DLC roadmap, but do not rely on DLC to make the game a hit.
-- Trade-off: DLC development diverts resources from the base game,
-- but it may extend lifespan and revenue.



-- Note: ~4,396 games were scraped from the Steam Store API.
-- After cleaning and (removing games priced in non-standard currencies),
-- 4,271 games remained for analysis.



-- Since this project orignated from my personal interest of building a game. here's what i've decided:
-- I have decided to play and study a few of the top games, and see what i would enjoy. 
-- Because i think for making games, enjoying the process is also a key.








































































































































































