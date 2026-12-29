CREATE DATABASE IF NOT EXISTS netflix_db;
USE netflix_db;
SELECT * FROM titles;
SELECT COUNT(*) FROM titles;
SELECT COUNT(*) FROM title_countries;
SELECT COUNT(*) FROM title_genres;
SELECT COUNT(*) FROM title_directors;

/*Movies vs TV shows, share of each year's new titles*/

SELECT year_added, type,
       COUNT(*) AS titles,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY year_added), 1) AS pct_of_year
FROM titles
WHERE year_added IS NOT NULL
GROUP BY year_added, type
ORDER BY year_added, type;

/*Library growth with year-over-year change (LAG)*/

WITH yearly AS (
  SELECT year_added, COUNT(*) AS titles
  FROM titles
  WHERE year_added IS NOT NULL
  GROUP BY year_added
)
SELECT year_added,
       titles,
       LAG(titles) OVER (ORDER BY year_added) AS prev_year_titles,
       ROUND(100 * (titles - LAG(titles) OVER (ORDER BY year_added))
             / LAG(titles) OVER (ORDER BY year_added), 1) AS yoy_growth_pct
FROM yearly
ORDER BY year_added;

/*Top 10 producing countries (RANK)
-- A title with 2 countries counts once for each country*/

SELECT country,
       COUNT(*) AS titles,
       RANK() OVER (ORDER BY COUNT(*) DESC) AS country_rank
FROM title_countries
GROUP BY country
ORDER BY titles DESC
LIMIT 10;

/*India's share of new titles each year*/

SELECT year_added,
       SUM(is_india = 'Yes') AS india_titles,
       COUNT(*) AS all_titles,
       ROUND(100 * SUM(is_india = 'Yes') / COUNT(*), 1) AS india_pct
FROM titles
WHERE year_added IS NOT NULL
GROUP BY year_added
ORDER BY year_added;

/*Top 3 genres in each of the top 5 countries (ROW_NUMBER)*/

WITH top_c AS (
  SELECT country
  FROM title_countries
  GROUP BY country
  ORDER BY COUNT(*) DESC
  LIMIT 5
),
g AS (
  SELECT tc.country, tg.genre, COUNT(*) AS titles,
         ROW_NUMBER() OVER (PARTITION BY tc.country ORDER BY COUNT(*) DESC) AS rn
  FROM title_countries tc
  JOIN top_c c ON c.country = tc.country
  JOIN title_genres tg ON tg.show_id = tc.show_id
  GROUP BY tc.country, tg.genre
)
SELECT country, genre, titles
FROM g
WHERE rn <= 3
ORDER BY country, rn;

/*Are movies getting shorter? Average length by release decade*/

SELECT release_decade,
       COUNT(*) AS movies,
       ROUND(AVG(movie_minutes), 0) AS avg_minutes
FROM titles
WHERE type = 'Movie' AND release_decade >= 1980 AND movie_minutes IS NOT NULL
GROUP BY release_decade
ORDER BY release_decade;

/*  Audience mix (kids, teens, adults) for movies and TV shows  */

SELECT type, audience,
       COUNT(*) AS titles,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY type), 1) AS pct_of_type
FROM titles
GROUP BY type, audience
ORDER BY type, titles DESC;

/* How old is the content when Netflix adds it? */

SELECT year_added,
       ROUND(AVG(years_to_add), 1) AS avg_years_between_release_and_add,
       SUM(years_to_add <= 1) AS new_releases,
       COUNT(*) AS titles
FROM titles
WHERE year_added IS NOT NULL AND years_to_add IS NOT NULL
GROUP BY year_added
ORDER BY year_added;

/* Most frequent directors (excluding unknown) */

SELECT director, COUNT(*) AS titles
FROM title_directors
GROUP BY director
ORDER BY titles DESC
LIMIT 10;

SELECT COUNT(*) AS total_titles,
       SUM(date_added IS NULL) AS missing_date_added,
       SUM(year_added IS NULL) AS missing_year_added,
       COUNT(date_added) AS titles_with_date
FROM titles;
