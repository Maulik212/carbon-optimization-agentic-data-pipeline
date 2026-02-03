{{
    config(
        materialized="table"
    )
}}

WITH forecast_weather AS (
    SELECT
        TO_TIMESTAMP(TIME) as forecast_timestamp,
        TEMPERATURE_2M,
        RELATIVE_HUMIDITY_2M,
        PRECIPITATION,
        WIND_SPEED_10M,
        WIND_DIRECTION_10M,
        CLOUD_COVER,
        PRESSURE_MSL,
        SURFACE_PRESSURE,
        HOUR(TO_TIMESTAMP(TIME)) as hour_of_day,
        DAYOFWEEK(TO_TIMESTAMP(TIME)) as day_of_week,
        DAYNAME(TO_TIMESTAMP(TIME)) as day_name,
        DATE(TO_TIMESTAMP(TIME)) as forecast_date,
        -- Weather categorization
        CASE
            WHEN TEMPERATURE_2M < 5 THEN 'Cold'
            WHEN TEMPERATURE_2M >= 5 AND TEMPERATURE_2M < 15 THEN 'Mild'
            WHEN TEMPERATURE_2M >= 15 THEN 'Warm'
            ELSE 'Unknown'
        END as temperature_category,
        CASE
            WHEN WIND_SPEED_10M < 5 THEN 'Calm'
            WHEN WIND_SPEED_10M >= 5 AND WIND_SPEED_10M < 15 THEN 'Moderate'
            WHEN WIND_SPEED_10M >= 15 THEN 'Windy'
            ELSE 'Unknown'
        END as wind_category,
        CASE
            WHEN CLOUD_COVER < 25 THEN 'Clear'
            WHEN CLOUD_COVER >= 25 AND CLOUD_COVER < 75 THEN 'Partly Cloudy'
            WHEN CLOUD_COVER >= 75 THEN 'Cloudy'
            ELSE 'Unknown'
        END as cloud_category,
        CASE
            WHEN PRECIPITATION = 0 THEN 'Dry'
            WHEN PRECIPITATION > 0 AND PRECIPITATION < 2.5 THEN 'Light Rain'
            WHEN PRECIPITATION >= 2.5 THEN 'Heavy Rain'
            ELSE 'Unknown'
        END as precipitation_category
    FROM {{ ref('uk_weather_forecast') }}
),

-- Get historical patterns by hour
hour_patterns AS (
    SELECT
        hour_of_day,
        avg_carbon_intensity as hour_avg_intensity,
        stddev_carbon_intensity as hour_stddev_intensity
    FROM {{ ref('carbon_by_hour') }}
),

-- Get historical patterns by day of week
day_patterns AS (
    SELECT
        day_of_week,
        avg_carbon_intensity as day_avg_intensity,
        stddev_carbon_intensity as day_stddev_intensity
    FROM {{ ref('carbon_by_day_of_week') }}
),

-- Get historical patterns by weather category
weather_patterns AS (
    SELECT
        temperature_category,
        wind_category,
        cloud_category,
        precipitation_category,
        avg_carbon_intensity as weather_avg_intensity,
        stddev_carbon_intensity as weather_stddev_intensity,
        observation_count
    FROM {{ ref('carbon_by_weather_category') }}
)

SELECT
    fw.forecast_timestamp,
    fw.forecast_date,
    fw.hour_of_day,
    fw.day_of_week,
    fw.day_name,
    fw.TEMPERATURE_2M,
    fw.WIND_SPEED_10M,
    fw.CLOUD_COVER,
    fw.PRECIPITATION,
    fw.temperature_category,
    fw.wind_category,
    fw.cloud_category,
    fw.precipitation_category,
    -- Predicted carbon intensity using weighted average of patterns
    ROUND(
        COALESCE(
            -- If we have exact weather pattern match, use it with higher weight (50%)
            -- Otherwise use hour (30%) and day (20%) patterns
            CASE 
                WHEN wp.weather_avg_intensity IS NOT NULL THEN
                    (wp.weather_avg_intensity * 0.5) + 
                    (hp.hour_avg_intensity * 0.3) + 
                    (dp.day_avg_intensity * 0.2)
                ELSE
                    (hp.hour_avg_intensity * 0.6) + 
                    (dp.day_avg_intensity * 0.4)
            END,
            hp.hour_avg_intensity  -- Fallback to hour pattern
        ), 
        2
    ) as predicted_carbon_intensity,
    -- Confidence score based on data availability
    CASE
        WHEN wp.weather_avg_intensity IS NOT NULL AND wp.observation_count >= 10 THEN 'High'
        WHEN wp.weather_avg_intensity IS NOT NULL AND wp.observation_count >= 5 THEN 'Medium'
        ELSE 'Low'
    END as prediction_confidence,
    -- Historical averages for reference
    ROUND(hp.hour_avg_intensity, 2) as hour_avg_intensity,
    ROUND(dp.day_avg_intensity, 2) as day_avg_intensity,
    ROUND(wp.weather_avg_intensity, 2) as weather_avg_intensity,
    wp.observation_count as weather_pattern_observations
FROM forecast_weather fw
LEFT JOIN hour_patterns hp ON fw.hour_of_day = hp.hour_of_day
LEFT JOIN day_patterns dp ON fw.day_of_week = dp.day_of_week
LEFT JOIN weather_patterns wp 
    ON fw.temperature_category = wp.temperature_category
    AND fw.wind_category = wp.wind_category
    AND fw.cloud_category = wp.cloud_category
    AND fw.precipitation_category = wp.precipitation_category
ORDER BY fw.forecast_timestamp

{{ with_test("count_greater_than", count=0, severity="warn") }}
{{ with_test("not_null", column="predicted_carbon_intensity", severity="warn") }}