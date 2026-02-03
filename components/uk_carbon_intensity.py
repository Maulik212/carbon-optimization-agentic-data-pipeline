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
    name="uk_carbon_intensity",
    strategy="full",
    tests=[
        test("count_greater_than", count=0, severity="warn"),
    ],
    on_schema_change="sync_all_columns",
)

@reader.list()
def list_partitions(context: ComponentExecutionContext) -> Generator[ListItem, None, None]:
    """
    Generate daily partitions for the last 30 days.
    
    Args:
        context: The execution context
    
    Yields:
        ListItem: Each day as a partition
    """
    end_date = datetime.utcnow().date()
    start_date = end_date - timedelta(days=30)
    
    current_date = start_date
    while current_date <= end_date:
        partition_name = current_date.strftime("%Y-%m-%d")
        yield ListItem(
            name=partition_name,
            fingerprint=partition_name
        )
        current_date += timedelta(days=1)
    
    log(f"Generated {(end_date - start_date).days + 1} daily partitions")

@reader.read()
def read_partition(context: ComponentExecutionContext, item: ListItem) -> pd.DataFrame:
    """
    Read carbon intensity data for a specific day from the UK Carbon Intensity API.
    
    Args:
        context: The execution context
        item: The partition information (date)
    
    Returns:
        DataFrame containing carbon intensity data for the day
    """
    date_str = item.name
    date_obj = datetime.strptime(date_str, "%Y-%m-%d")
    
    # API expects ISO 8601 format with time
    from_time = date_obj.strftime("%Y-%m-%dT00:00Z")
    to_time = (date_obj + timedelta(days=1)).strftime("%Y-%m-%dT00:00Z")
    
    url = f"https://api.carbonintensity.org.uk/intensity/{from_time}/{to_time}"
    
    max_retries = 3
    retry_delay = 2
    
    for attempt in range(max_retries):
        try:
            log(f"Fetching carbon intensity data for {date_str} (attempt {attempt + 1}/{max_retries})")
            response = requests.get(url, timeout=30)
            
            # Handle rate limiting
            if response.status_code == 429:
                log(f"Rate limited, waiting {retry_delay} seconds before retry")
                sleep(retry_delay)
                retry_delay *= 2
                continue
            
            response.raise_for_status()
            data = response.json()
            
            # Extract the data array
            if "data" not in data or not data["data"]:
                log(f"No data available for {date_str}")
                return pd.DataFrame()
            
            records = []
            for entry in data["data"]:
                record = {
                    "time_from": entry.get("from"),
                    "time_to": entry.get("to"),
                    "intensity_forecast": entry.get("intensity", {}).get("forecast"),
                    "intensity_actual": entry.get("intensity", {}).get("actual"),
                    "intensity_index": entry.get("intensity", {}).get("index"),
                }
                records.append(record)
            
            df = pd.DataFrame(records)
            log(f"Successfully fetched {len(df)} records for {date_str}")
            return df
            
        except requests.exceptions.RequestException as e:
            log(f"Error fetching data for {date_str}: {str(e)}")
            if attempt == max_retries - 1:
                log(f"Max retries reached for {date_str}, returning empty DataFrame")
                return pd.DataFrame()
            sleep(retry_delay)
            retry_delay *= 2
    
    return pd.DataFrame()