import pandas as pd
from datetime import datetime, timedelta
from typing import Generator
import requests
from time import sleep

from ascend.application.context import ComponentExecutionContext
from ascend.common.events import log
from ascend.common.filters import ListItem
from ascend.resources import CustomPythonPartitionedReader, test

reader = CustomPythonPartitionedReader(
    name="uk_weather_forecast",
    strategy="full",
    tests=[
        test("count_greater_than", count=0, severity="warn"),
    ],
    on_schema_change="sync_all_columns",
)

@reader.list()
def list_partitions(context: ComponentExecutionContext) -> Generator[ListItem, None, None]:
    """
    Generate daily partitions for the next 7 days.
    
    Args:
        context: The execution context
    
    Yields:
        ListItem: Each day as a partition
    """
    start_date = datetime.utcnow().date()
    end_date = start_date + timedelta(days=7)
    
    current_date = start_date
    while current_date < end_date:
        partition_name = current_date.strftime("%Y-%m-%d")
        yield ListItem(
            name=partition_name,
            fingerprint=partition_name
        )
        current_date += timedelta(days=1)
    
    log(f"Generated 7 daily forecast partitions")

@reader.read()
def read_partition(context: ComponentExecutionContext, item: ListItem) -> pd.DataFrame:
    """
    Read weather forecast data for a specific day from the Open-Meteo API.
    Uses London coordinates as a representative location for UK weather.
    
    Args:
        context: The execution context
        item: The partition information (date)
    
    Returns:
        DataFrame containing weather forecast data for the day
    """
    date_str = item.name
    
    # London coordinates (representative for UK)
    latitude = 51.5074
    longitude = -0.1278
    
    # Open-Meteo API endpoint for forecast weather data
    url = "https://api.open-meteo.com/v1/forecast"
    
    params = {
        "latitude": latitude,
        "longitude": longitude,
        "start_date": date_str,
        "end_date": date_str,
        "hourly": [
            "temperature_2m",
            "relative_humidity_2m",
            "precipitation",
            "wind_speed_10m",
            "wind_direction_10m",
            "cloud_cover",
            "pressure_msl",
            "surface_pressure",
        ],
        "timezone": "UTC",
    }
    
    max_retries = 3
    retry_delay = 2
    
    for attempt in range(max_retries):
        try:
            log(f"Fetching weather forecast for {date_str} (attempt {attempt + 1}/{max_retries})")
            response = requests.get(url, params=params, timeout=30)
            
            # Handle rate limiting
            if response.status_code == 429:
                log(f"Rate limited, waiting {retry_delay} seconds before retry")
                sleep(retry_delay)
                retry_delay *= 2
                continue
            
            response.raise_for_status()
            data = response.json()
            
            # Extract hourly data
            if "hourly" not in data or not data["hourly"]:
                log(f"No weather forecast available for {date_str}")
                return pd.DataFrame()
            
            hourly = data["hourly"]
            
            # Create DataFrame from hourly data
            df = pd.DataFrame({
                "time": hourly.get("time", []),
                "temperature_2m": hourly.get("temperature_2m", []),
                "relative_humidity_2m": hourly.get("relative_humidity_2m", []),
                "precipitation": hourly.get("precipitation", []),
                "wind_speed_10m": hourly.get("wind_speed_10m", []),
                "wind_direction_10m": hourly.get("wind_direction_10m", []),
                "cloud_cover": hourly.get("cloud_cover", []),
                "pressure_msl": hourly.get("pressure_msl", []),
                "surface_pressure": hourly.get("surface_pressure", []),
            })
            
            if df.empty:
                log(f"Empty DataFrame for {date_str}")
                return df
            
            log(f"Successfully fetched {len(df)} hourly forecast records for {date_str}")
            return df
            
        except requests.exceptions.RequestException as e:
            log(f"Error fetching weather forecast for {date_str}: {str(e)}")
            if attempt == max_retries - 1:
                log(f"Max retries reached for {date_str}, returning empty DataFrame")
                return pd.DataFrame()
            sleep(retry_delay)
            retry_delay *= 2
    
    return pd.DataFrame()