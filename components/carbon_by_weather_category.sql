{{
    config(
        materialized="table"
    )
}}

SELECT
    temperature_category,
    wind_category,
    cloud_category,
    precipitation_category,
    COUNT(*) as observation_count,
    ROUND(AVG(INTENSITY_ACTUAL), 2) as avg_carbon_intensity,
    ROUND(MIN(INTENSITY_ACTUAL), 2) as min_carbon_intensity,
    ROUND(MAX(INTENSITY_ACTUAL), 2) as max_carbon_intensity,
    ROUND(STDDEV(INTENSITY_ACTUAL), 2) as stddev_carbon_intensity,
    -- Calculate percentage of observations in each intensity index
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'very low' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_very_low,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'low' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_low,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'moderate' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_moderate,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'high' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_high,
    ROUND(SUM(CASE WHEN INTENSITY_INDEX = 'very high' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) as pct_very_high
FROM {{ ref('weather_carbon_joined') }}
WHERE INTENSITY_ACTUAL IS NOT NULL
GROUP BY
    temperature_category,
    wind_category,
    cloud_category,
    precipitation_category
ORDER BY
    avg_carbon_intensity DESC

{{ with_test("count_greater_than", count=0, severity="warn") }}
{{ with_test("not_null", column="avg_carbon_intensity", severity="warn") }}