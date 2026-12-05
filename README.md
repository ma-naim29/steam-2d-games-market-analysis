# Steam 2D Games Market Intelligence

### An Exploratory Data Analysis of Popularity, Pricing, Genres, Features and Success Patterns in the Steam 2D Gaming Market

## 1. Project Background

This project started with a personal interest in game development.

I've been interested in developing my own 2D game. Before committing significant time and resources to development, however, I wanted to understand the market I was entering.

What kinds of 2D games do players enjoy? Which genres are more commonly represented among successful games? Does pricing have a relationship with popularity? Are features such as multiplayer, DLC, platform support and localization associated with success?

Rather than relying entirely on personal preferences or assumptions, I wanted to investigate these questions using actual market data.

Steam was a natural place to start. I decided to collect information about 2D games on the platform and approach the investigation as a data analytics project.

There was another motivation behind this decision. As someone building a career in data analytics, I wanted to create a portfolio project that demonstrated more than writing SQL queries against a prepared dataset. I wanted to experience the complete analytical process: collecting data, cleaning it, structuring it, investigating meaningful questions and communicating the findings.

This project therefore has two objectives:

- **Data Analytics:** Demonstrate practical skills in Python, MySQL, SQL-based data cleaning and exploratory analysis.
- **Game Development Research:** Understand patterns associated with successful 2D games and use the findings to inform my own game-development decisions.

## 2. Research Objective

The central question guiding this project is:

**What characteristics are associated with successful 2D games on Steam?**

The analysis investigates popularity distribution, genres, pricing, monetization, game features, platform availability and language support.

The goal is not to find a guaranteed formula for creating a successful game. Instead, I wanted to identify meaningful patterns, challenge assumptions and understand which characteristics are associated with reaching the highest popularity levels.

## 3. Data Collection

I started with a publicly available Steam games dataset from Kaggle. After narrowing the scope to relevant 2D games, I used Python to retrieve additional information from the Steam Store API.

The Python collection script was designed to retrieve information using Steam App IDs and save the collected records into a CSV file.

### Python Collection Results

The collection process attempted to retrieve information for 4,350 games.

| Metric                 |                      Result |
| ---------------------- | --------------------------: |
| Games attempted        |                       4,350 |
| Successfully retrieved |                       4,295 |
| Failed requests        |                          55 |
| Success rate           |                      98.74% |
| Failure rate           |                       1.26% |
| Execution time         | Approximately 263.9 minutes |

### Data Collection Evidence

The following screenshot shows the actual output from the Python collection script.



The retrieved records were saved in `steam_games_full.csv` for further processing.

## 4. Dataset Scope

The analysis focuses on:

- 2D games.
- Games released between 2017 and 2025.
- Games with at least 50 Steam recommendations.
- Games with prices available in USD, alongside free games.

Approximately 4,396 records were collected from the Steam Store API. Following data cleaning and the removal of games with non-USD currencies, 4,271 games remained in the final analysis dataset.

The dataset is a filtered sample of the Steam market, not a representation of every 2D game available on the platform.

## 5. Tools and Technologies

| Technology | Application                                      |
| ---------- | ------------------------------------------------ |
| Python     | Data collection through the Steam Store API      |
| MySQL      | Data storage, cleaning and transformation        |
| SQL        | Exploratory data analysis and analytical queries |
| GitHub     | Source code and project documentation            |

## 6. Data Cleaning and Preparation

Before beginning the analysis, I prepared the original data in MySQL.

The cleaning process included:

- Creating a separate working table to preserve the original raw data.
- Checking for duplicate App IDs and investigating duplicate game names.
- Standardizing release dates from different date formats.
- Correcting manually verified release-date inconsistencies.
- Investigating and correcting pricing and currency fields.
- Separating numerical prices from currency information.
- Correcting encoding issues in game names, developers, publishers and descriptions.
- Investigating missing values in important fields.
- Removing games priced in currencies other than USD from the analysis dataset.

### Analysis Table Preparation

After cleaning, I created a separate `games_analysis` table for the analytical work.

Additional columns were created to support the investigation:

- `release_year`
- `release_month`
- `release_month_name`
- `price_category`
- `recommendations_category`

I also created two normalized tables:

| Table             | Purpose                                                   |
| ----------------- | --------------------------------------------------------- |
| `games_analysis`  | Main game-level analysis table                            |
| `game_genres`     | One row per game and associated genre                     |
| `game_categories` | One row per game and associated Steam category or feature |

This was necessary because individual games can have multiple genres and Steam features. Separating these values allowed me to analyze them independently instead of treating combinations as single categories.

## 7. Defining Popularity and Success

I used Steam recommendations as a proxy for game popularity.

To identify highly popular games, I used the SQL `PERCENT_RANK()` window function to calculate the 99th percentile of the recommendation distribution.

The resulting threshold was:

**40,046 recommendations**

Games with at least 40,046 recommendations were classified as top-1% hits.

This identified 43 games in the final analysis dataset.

This percentile-based classification provided a consistent benchmark for comparing hit rates across genres, price categories, features and other characteristics.

Recommendations should be interpreted as a popularity indicator, not actual sales, revenue or profitability.

## 8. Research Questions and Findings

The analysis was organized around 11 research questions.

### Q1. How is popularity distributed across 2D games, and how concentrated is the market among a small number of highly popular games?

**Finding:**

Popularity is highly concentrated.

Approximately 92% of the analyzed games have fewer than 5,000 recommendations.

- 3.91% have between 5,000 and 9,999 recommendations.
- 3.32% have between 10,000 and 49,999 recommendations.
- Only 0.78% have at least 50,000 recommendations.

This suggests that reaching high popularity levels is relatively uncommon in the 2D Steam market.

### Q2. Which game genres have the highest hit rates, and are some genres more likely to produce highly popular games?

**Finding:**

Action recorded the highest hit rate among the major gameplay genres at **1.66%**.

Other notable results included:

| Genre / Classification | Hit Rate |
| ---------------------- | -------: |
| Action                 |    1.66% |
| Simulation             |    1.12% |
| Indie                  |    1.08% |
| Sports                 |    1.01% |
| Strategy               |    0.87% |
| Adventure              |    0.84% |
| RPG                    |    0.80% |
| Casual                 |    0.62% |

Indie also had the largest representation among the top 1% of hit games, with 35 games.

However, Indie is a market/development classification rather than a conventional gameplay genre, so it should be interpreted separately.

### Q3. How has the hit rate of 2D Steam games changed from year to year?

**Finding:**

The yearly hit rate fluctuates rather than following a consistent upward or downward trend.

The highest complete-year hit rate was observed in 2019 at approximately **1.88%**.

2026 was excluded because the year was incomplete.

### Q4. What characteristics are common among the most successful 2D games?

**Finding:**

Among the 43 top-1% hit games:

- The average game price was below $10 USD.
- The average game had more than five DLCs.
- Action and Adventure were the most represented gameplay genres.
- Windows was supported by all hit games.

This provides an overview of the characteristics of highly popular games, while the remaining questions investigate individual relationships in greater detail.

### Q5. What price range is associated with higher popularity among 2D Steam games?

**Finding:**

Higher-priced categories generally recorded higher hit rates than lower-priced categories.

| Price Category | Hit Rate |
| -------------- | -------: |
| $30–39.99      |    9.09% |
| $20–29.99      |    2.63% |
| $10–19.99      |    2.42% |
| $5–9.99        |    1.22% |
| Under $5       |    0.47% |
| Free           |    0.00% |

The $30–39.99 category had the highest observed hit rate, but it contained only 22 games and two hits.

The $10–19.99 and $20–29.99 categories also performed relatively well.

Although lower-priced games contributed more hits in absolute numbers, their hit rates were lower.

### Q6. Which genre and price combinations are associated with higher hit rates?

**Finding:**

The $10–19.99 price range showed relatively high hit rates across several major genres.

Notable combinations included:

| Genre     | Price Category | Hit Rate |
| --------- | -------------- | -------: |
| Strategy  | $10–19.99      |    4.76% |
| Indie     | $10–19.99      |    3.53% |
| Casual    | $10–19.99      |    3.30% |
| Action    | $10–19.99      |    2.46% |
| Adventure | $10–19.99      |    2.40% |
| RPG       | $10–19.99      |    1.94% |

This suggests that mid-priced games may have a stronger association with reaching the top 1% than lower-priced games across several genres.

### Q7. Are free games more or less likely to become hits than paid games?

**Finding:**

| Pricing Model | Games | Hit Games | Hit Rate |
| ------------- | ----: | --------: | -------: |
| Paid          | 4,203 |        43 |    1.02% |
| Free          |    65 |         0 |    0.00% |

Paid games recorded a 1.02% hit rate, while none of the 65 free games reached the top-1% threshold.

However, the relatively small number of free games limits the strength of this comparison.

### Q8. Which Steam features are associated with higher popularity among 2D games?

**Finding:**

Games with DLC recorded a substantially higher hit rate than games without DLC.

| DLC Status | Games | Hits | Hit Rate | Average Recommendations |
| ---------- | ----: | ---: | -------: | ----------------------: |
| With DLC   | 1,986 |   41 |    2.06% |                   4,512 |
| No DLC     | 2,282 |    2 |    0.09% |                   1,164 |

Among the selected Steam features:

| Feature                    | Hit Rate |
| -------------------------- | -------: |
| Steam Workshop             |    3.69% |
| Online PvP                 |    2.97% |
| Cross-Platform Multiplayer |    2.94% |
| Online Co-op               |    2.86% |
| Includes Level Editor      |    2.70% |
| Adjustable Difficulty      |    2.53% |

Online Co-op also recorded the highest average recommendations among the selected features, at 8,933.

A separate analysis found that games with at least one selected community or multiplayer feature had higher hit rates than games without these features.

However, adding more features did not consistently correspond to higher popularity.

An important limitation is that DLC may be added after a game becomes successful. The analysis therefore cannot establish that DLC causes higher popularity.

### Q9. Do games that support more platforms tend to be more popular?

**Finding:**

| Platform Count | Games | Hit Rate |
| -------------- | ----: | -------: |
| 1 platform     | 2,618 |    0.69% |
| 2 platforms    |   867 |    1.73% |
| 3 platforms    |   783 |    1.28% |

Multi-platform games generally recorded higher hit rates and average recommendations than games supporting only one platform.

Looking at specific combinations:

| Platform Combination  | Hit Rate |
| --------------------- | -------: |
| Windows + Mac         |    1.98% |
| Windows + Mac + Linux |    1.28% |
| Windows only          |    0.69% |
| Windows + Linux       |    0.63% |

Windows + Mac games had the highest observed hit rate.

This suggests that the relationship may be more closely associated with Mac support than simply increasing the number of supported platforms.

### Q10. Is broader language support associated with higher popularity among 2D Steam games?

**Finding:**

Games supporting more languages generally showed higher hit rates and average recommendation counts.

| Language Group | Games | Hits | Hit Rate | Average Recommendations |
| -------------- | ----: | ---: | -------: | ----------------------: |
| 1–3            | 1,737 |    4 |    0.23% |                   1,210 |
| 4–6            |   713 |    6 |    0.84% |                   1,978 |
| 7–9            |   671 |    1 |    0.15% |                   1,952 |
| 10–12          |   605 |   17 |    2.81% |                   5,460 |
| 13–15          |   277 |    9 |    3.25% |                   6,007 |
| 16+            |   214 |    6 |    2.80% |                   8,117 |

The 13–15 language group recorded the highest hit rate at 3.25%, while the 16+ group recorded the highest average recommendations.

This suggests that broader localization is associated with higher popularity, although the relationship is not perfectly linear.

### Q11. Which successful 2D games should I study to understand the gameplay, design and features associated with popular games?

**Finding:**

The top-1% analysis produced a list of 43 successful games.

Rather than treating these games as a ranking of the best games, I wanted to use them as a starting point for practical game-development research.

The objective is to select a diverse group of games and study their:

- Gameplay loops.
- Combat and progression systems.
- Level and world design.
- Difficulty and replayability.
- Art direction and presentation.
- Storytelling and player engagement.

Some examples worth studying include Hollow Knight, Celeste, Vampire Survivors, Balatro, Cuphead, Factorio, Dead Cells, Inscryption, GRIS and Nine Sols.

The intention is to understand different successful design approaches and identify ideas that could inform my own game.

## 9. Business and Game-Development Recommendations

Based on the analysis, I developed six practical recommendations for my own game-development direction.

These are hypotheses informed by the observed market patterns, not guaranteed strategies for success.

### 1. Focus on 2D Action/Adventure

Action had the highest hit rate among the major gameplay genres at 1.66%, while Action and Adventure were the most represented gameplay genres among top-1% games.

**Direction:** Explore a 2D Action/Adventure concept.

**Trade-off:** Action is competitive, and its observed hit rate is still relatively low.

### 2. Consider a $10–19.99 USD Price Point

This price range showed relatively high hit rates across several major genres.

**Direction:** Consider pricing within the $10–19.99 range.

**Trade-off:** A higher price may reduce sales volume, while a lower price may increase reach but reduce revenue per sale.

### 3. Prioritize Windows and Mac Support

Windows was supported by every hit game, and Windows + Mac games recorded the highest hit rate among the platform combinations analyzed.

**Direction:** Prioritize Windows and consider Mac support.

**Trade-off:** Supporting additional platforms requires development and testing effort. Linux support can be evaluated separately.

### 4. Consider Broader Localization

Games supporting 13–15 languages recorded the highest hit rate at 3.25%.

**Direction:** Consider broader localization as part of the release strategy.

**Trade-off:** Translation and localization require additional time and budget.

### 5. Include a Meaningful Community Feature

Steam Workshop and multiplayer-related features showed relatively high hit rates.

**Direction:** Explore a strong community feature, such as Steam Workshop or Online Co-op, if it fits the game's design.

**Trade-off:** Multiplayer and community systems introduce additional development complexity. More features do not automatically mean greater success.

### 6. Plan for Potential Post-Launch DLC

Games with DLC had substantially higher hit rates and average recommendations.

**Direction:** Consider a post-launch content roadmap.

**Trade-off:** Successful games may be more likely to receive DLC in the first place. The analysis does not establish that DLC causes success.

## 10. Limitations and Considerations

Several limitations should be considered when interpreting the results:

- Steam recommendations are a proxy for popularity, not actual sales or revenue.
- The dataset represents a filtered sample of 2D games rather than the entire Steam market.
- The analysis identifies associations, not causal relationships.
- Some categories contain relatively small samples, making their hit rates less reliable.
- Current platform availability may differ from availability at the time of release.
- Language-count anomalies were excluded from the grouped localization analysis.
- Developer information does not reliably identify the actual size of development teams.
- The results reflect the data collected for this project and may change as games accumulate recommendations.

## 11. Project Files

The repository contains the following project materials:

| File / Folder                         | Description                                    |
| ------------------------------------- | ---------------------------------------------- |
| `python/pull_steam_data.py`           | Python script used for Steam data collection   |
| `SQL/data_cleaning.sql`               | SQL cleaning and validation queries            |
| `SQL/preparing_data_for_analysis.sql` | Creation and preparation of the analysis table |
| `SQL/analysis.sql`                    | SQL queries covering the 11 research questions |
| `images/python_data_collection.png`   | Screenshot of the Python collection results    |
| `appid.csv`                           | Steam App ID list(Filtered)                    |
| `steam_games_full.csv`                | Collected Steam game data                      |

## 12. Conclusion

What started as a personal attempt to understand the market for my future 2D game became a complete exploratory data analysis project.

Through Python and MySQL, I collected and prepared game data, developed a structured analysis database and investigated 11 research questions.

The project helped me understand how popularity is distributed across the market and identify characteristics associated with highly popular games.

More importantly, it demonstrated how data analysis can be used to investigate real questions, challenge assumptions and support practical decisions.

**The objective was never to find a guaranteed formula for creating a successful game. It was to make better-informed decisions by combining market data with thoughtful research.**
