{{
    config(
        materialized="table"
    )
}}

WITH hourly_predictions AS (
    SELECT
        forecast_timestamp,
        forecast_date,
        day_name,
        hour_of_day,
        predicted_carbon_intensity,
        prediction_confidence,
        TEMPERATURE_2M,
        WIND_SPEED_10M,
        CLOUD_COVER
    FROM {{ ref('carbon_intensity_predictions') }}
),

-- Calculate 5-hour rolling average carbon intensity
rolling_windows AS (
    SELECT
        forecast_date,
        day_name,
        hour_of_day as window_start_hour,
        predicted_carbon_intensity,
        -- Calculate average for 5-hour window starting at this hour
        AVG(predicted_carbon_intensity) OVER (
            PARTITION BY forecast_date 
            ORDER BY hour_of_day 
            ROWS BETWEEN CURRENT ROW AND 4 FOLLOWING
        ) as window_avg_intensity,
        -- Count hours in window (to handle end of day)
        COUNT(*) OVER (
            PARTITION BY forecast_date 
            ORDER BY hour_of_day 
            ROWS BETWEEN CURRENT ROW AND 4 FOLLOWING
        ) as hours_in_window,
        -- Get weather conditions for the window start
        FIRST_VALUE(TEMPERATURE_2M) OVER (
            PARTITION BY forecast_date 
            ORDER BY hour_of_day 
            ROWS BETWEEN CURRENT ROW AND 4 FOLLOWING
        ) as window_start_temp,
        FIRST_VALUE(WIND_SPEED_10M) OVER (
            PARTITION BY forecast_date 
            ORDER BY hour_of_day 
            ROWS BETWEEN CURRENT ROW AND 4 FOLLOWING
        ) as window_start_wind,
        FIRST_VALUE(CLOUD_COVER) OVER (
            PARTITION BY forecast_date 
            ORDER BY hour_of_day 
            ROWS BETWEEN CURRENT ROW AND 4 FOLLOWING
        ) as window_start_cloud
    FROM hourly_predictions
),

-- Rank windows by carbon intensity for each day
ranked_windows AS (
    SELECT
        forecast_date,
        day_name,
        window_start_hour,
        window_start_hour + 4 as window_end_hour,
        ROUND(window_avg_intensity, 2) as avg_carbon_intensity,
        ROUND(window_start_temp, 2) as temperature,
        ROUND(window_start_wind, 2) as wind_speed,
        window_start_cloud as cloud_cover,
        hours_in_window,
        ROW_NUMBER() OVER (
            PARTITION BY forecast_date 
            ORDER BY window_avg_intensity ASC, window_start_hour ASC
        ) as rank_within_day
    FROM rolling_windows
    WHERE hours_in_window = 5  -- Only complete 5-hour windows
)

SELECT
    forecast_date,
    day_name,
    rank_within_day as interval_rank,
    window_start_hour,
    window_end_hour,
    LPAD(window_start_hour::VARCHAR, 2, '0') || ':00 - ' || 
    LPAD(window_end_hour::VARCHAR, 2, '0') || ':00' as time_interval,
    avg_carbon_intensity,
    temperature,
    wind_speed,
    cloud_cover,
    -- Calculate potential carbon savings vs daily average
    ROUND(
        (SELECT AVG(predicted_carbon_intensity) 
         FROM hourly_predictions hp 
         WHERE hp.forecast_date = ranked_windows.forecast_date) - avg_carbon_intensity,
        2
    ) as carbon_savings_vs_avg,
    -- Recommendation text
    CASE
        WHEN rank_within_day = 1 THEN 'BEST - Lowest carbon intensity window'
        WHEN rank_within_day <= 3 THEN 'GOOD - Low carbon intensity window'
        ELSE 'ACCEPTABLE - Moderate carbon intensity window'
    END as recommendation
FROM ranked_windows
WHERE rank_within_day <= 5  -- Top 5 windows per day
ORDER BY forecast_date, rank_within_day

{{ with_test("count_equal", count=35, severity="warn") }}
{{ with_test("not_null", column="avg_carbon_intensity", severity="warn") }}
{{ with_test("not_null", column="time_interval", severity="warn") }}