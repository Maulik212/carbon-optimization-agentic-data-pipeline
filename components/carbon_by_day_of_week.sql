{{
    config(
        materialized="table"
    )
}}

SELECT
    day_of_week,
    day_name,
    COUNT(*) as observation_count,
    ROUND(AVG(INTENSITY_ACTUAL), 2) as avg_carbon_intensity,
    ROUND(MIN(INTENSITY_ACTUAL), 2) as min_carbon_intensity,
    ROUND(MAX(INTENSITY_ACTUAL), 2) as max_carbon_intensity,
    ROUND(STDDEV(INTENSITY_ACTUAL), 2) as stddev_carbon_intensity,
    ROUND(MEDIAN(INTENSITY_ACTUAL), 2) as median_carbon_intensity,
    -- Average weather conditions by day of week
    ROUND(AVG(TEMPERATURE_2M), 2) as avg_temperature,
    ROUND(AVG(WIND_SPEED_10M), 2) as avg_wind_speed,
    ROUND(AVG(CLOUD_COVER), 2) as avg_cloud_cover,
    -- Percentage of observations in each intensity index
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'very low' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_very_low,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'low' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_low,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'moderate' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_moderate,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'high' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_high,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'very high' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_very_high
FROM {{ ref('weather_carbon_joined') }}
WHERE INTENSITY_ACTUAL IS NOT NULL
GROUP BY day_of_week, day_name
ORDER BY day_of_week

{{ with_test("count_equal", count=7, severity="warn") }}
{{ with_test("not_null", column="avg_carbon_intensity", severity="warn") }}