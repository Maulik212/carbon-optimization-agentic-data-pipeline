{{
    config(
        materialized="table"
    )
}}

WITH carbon_data AS (
    SELECT
        TO_TIMESTAMP("FROM") as timestamp,
        INTENSITY_FORECAST,
        INTENSITY_ACTUAL,
        INTENSITY_INDEX,
        HOUR(TO_TIMESTAMP("FROM")) as hour_of_day,
        DAYOFWEEK(TO_TIMESTAMP("FROM")) as day_of_week,
        DAYNAME(TO_TIMESTAMP("FROM")) as day_name,
        DATE(TO_TIMESTAMP("FROM")) as date
    FROM {{ ref('uk_carbon_intensity') }}
),

weather_data AS (
    SELECT
        TO_TIMESTAMP(TIME) as timestamp,
        TEMPERATURE_2M,
        RELATIVE_HUMIDITY_2M,
        PRECIPITATION,
        WIND_SPEED_10M,
        WIND_DIRECTION_10M,
        CLOUD_COVER,
        PRESSURE_MSL,
        SURFACE_PRESSURE
    FROM {{ ref('uk_weather') }}
)

SELECT
    c.timestamp,
    c.date,
    c.hour_of_day,
    c.day_of_week,
    c.day_name,
    c.INTENSITY_FORECAST,
    c.INTENSITY_ACTUAL,
    c.INTENSITY_INDEX,
    w.TEMPERATURE_2M,
    w.RELATIVE_HUMIDITY_2M,
    w.PRECIPITATION,
    w.WIND_SPEED_10M,
    w.WIND_DIRECTION_10M,
    w.CLOUD_COVER,
    w.PRESSURE_MSL,
    w.SURFACE_PRESSURE,
    -- Weather categorization
    CASE
        WHEN w.TEMPERATURE_2M < 5 THEN 'Cold'
        WHEN w.TEMPERATURE_2M >= 5 AND w.TEMPERATURE_2M < 15 THEN 'Mild'
        WHEN w.TEMPERATURE_2M >= 15 THEN 'Warm'
        ELSE 'Unknown'
    END as temperature_category,
    CASE
        WHEN w.WIND_SPEED_10M < 5 THEN 'Calm'
        WHEN w.WIND_SPEED_10M >= 5 AND w.WIND_SPEED_10M < 15 THEN 'Moderate'
        WHEN w.WIND_SPEED_10M >= 15 THEN 'Windy'
        ELSE 'Unknown'
    END as wind_category,
    CASE
        WHEN w.CLOUD_COVER < 25 THEN 'Clear'
        WHEN w.CLOUD_COVER >= 25 AND w.CLOUD_COVER < 75 THEN 'Partly Cloudy'
        WHEN w.CLOUD_COVER >= 75 THEN 'Cloudy'
        ELSE 'Unknown'
    END as cloud_category,
    CASE
        WHEN w.PRECIPITATION = 0 THEN 'Dry'
        WHEN w.PRECIPITATION > 0 AND w.PRECIPITATION < 2.5 THEN 'Light Rain'
        WHEN w.PRECIPITATION >= 2.5 THEN 'Heavy Rain'
        ELSE 'Unknown'
    END as precipitation_category
FROM carbon_data c
LEFT JOIN weather_data w
    ON DATE_TRUNC('HOUR', c.timestamp) = w.timestamp

{{ with_test("not_null", column="timestamp", severity="warn") }}
{{ with_test("not_null", column="INTENSITY_ACTUAL", severity="warn") }}
{{ with_test("count_greater_than", count=0, severity="warn") }}