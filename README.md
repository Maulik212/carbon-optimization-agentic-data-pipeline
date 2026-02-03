# Carbon Optimization Pipeline 🌍⚡

An intelligent data pipeline that reduces operational carbon emissions by **14.6%** through ML-powered scheduling optimization. Built during the Agentic Data & Analytics Bootcamp with [Ascend.io](https://ascend.io).

![Carbon Optimization Dashboard](docs/screenshots/dashboard-preview.png)

## 🎯 Overview

This project combines real-time weather forecasts with UK electricity grid carbon intensity data to help organizations schedule energy-intensive operations during periods of lowest carbon impact.

**The Problem:** Energy-intensive operations (data processing, manufacturing, charging) contribute significantly to carbon emissions. Grid carbon intensity varies dramatically throughout the day—from 104 gCO₂/kWh at night to 180+ gCO₂/kWh during peak hours.

**The Solution:** An automated pipeline that:
- Ingests real-time carbon intensity and weather data
- Analyzes historical patterns (1,473+ observations)
- Generates 7-day ML-powered forecasts
- Identifies optimal low-carbon operation windows
- Quantifies environmental and cost impact

## 📊 Key Results

| Metric | Value | Impact |
|--------|-------|--------|
| **Carbon Reduction** | 14.6% | By scheduling during optimal windows |
| **Weekly Savings** | 1,550 kg CO₂ | Per 100 operations (1,000 kWh each) |
| **Annual Savings** | 80,600 kg CO₂ | Per 5,200 operations/year |
| **Optimal Windows** | 7 per week | 28 hours of best scheduling opportunities |
| **Best Window Average** | 126.4 gCO₂/kWh | vs. 141.9 random timing |

## 🔍 Key Insights Discovered

### When is Energy Cleanest?

**By Time of Day:**
- 🌙 **Midnight-4am**: Cleanest period (~116 gCO₂/kWh)
- ☀️ **4pm-6pm**: Dirtiest period (~181 gCO₂/kWh)
- 📈 **Morning ramp**: Sharp increase 5am-8am as demand rises
- 📉 **Evening decline**: Drops after 8pm as demand decreases

**By Day of Week:**
- ✅ **Friday**: Cleanest day (125.7 gCO₂/kWh)
- ❌ **Monday**: Highest intensity (170.3 gCO₂/kWh)
- 📅 **Weekend effect**: 15-20% lower than weekdays

**By Weather Conditions:**
- 🌬️ **Mild + Windy**: Cleanest (108.1 gCO₂/kWh) - 35% below average
- ❄️ **Cold + Calm**: Highest (202.9 gCO₂/kWh) - low renewables, high heating demand
- 💨 **Wind power correlation**: High wind speeds = lower carbon intensity

## 🏗️ Architecture

### Data Pipeline Flow

```
┌─────────────────────┐     ┌──────────────────────┐
│ UK Carbon Intensity │────▶│  uk_carbon_intensity │
│        API          │     │   (Python Reader)    │
└─────────────────────┘     └──────────┬───────────┘
                                       │
┌─────────────────────┐     ┌──────────▼───────────┐     ┌────────────────────────┐
│   Open-Meteo API    │────▶│     uk_weather       │────▶│ weather_carbon_joined  │
│   (Weather Data)    │     │   (Python Reader)    │     │    (SQL Transform)     │
└─────────────────────┘     └──────────────────────┘     └──────────┬─────────────┘
                                                                     │
┌─────────────────────┐                                             ├──▶ carbon_by_hour
│  Weather Forecast   │────▶ uk_weather_forecast                    ├──▶ carbon_by_day_of_week
│        API          │              │                               └──▶ carbon_by_weather_category
└─────────────────────┘              │                                          │
                                     ▼                                          │
                          carbon_intensity_predictions ◀────────────────────────┘
                                     │
                                     ▼
                        optimal_low_carbon_intervals
```

### Technology Stack

- **Platform**: [Ascend.io](https://ascend.io) - Unified data engineering platform
- **Languages**: Python 3.11+, SQL (DuckDB/Snowflake)
- **Python Libraries**: 
  - `pandas` - Data manipulation
  - `ibis` - SQL expression framework
  - `requests` - API calls
- **Data Sources**:
  - [UK Carbon Intensity API](https://carbonintensity.org.uk/) - Real-time grid data
  - [Open-Meteo API](https://open-meteo.com/) - Weather forecasts
- **Visualization**: Recharts, React, HTML/CSS

## 📁 Project Structure

```
carbon-optimization-pipeline/
├── README.md                                    # This file
├── LICENSE                                      # MIT License
├── .gitignore                                   # Git ignore rules
├── flows/
│   └── carbon_weather_analysis/
│       ├── carbon_weather_analysis.yaml         # Flow definition
│       └── components/
│           ├── uk_carbon_intensity.py           # Carbon API reader (30-day partitions)
│           ├── uk_weather.py                    # Weather API reader (30-day partitions)
│           ├── uk_weather_forecast.py           # 7-day forecast reader
│           ├── weather_carbon_joined.sql        # Join carbon + weather data
│           ├── carbon_by_weather_category.sql   # Aggregate by weather
│           ├── carbon_by_hour.sql               # Hourly patterns
│           ├── carbon_by_day_of_week.sql        # Daily patterns
│           ├── carbon_intensity_predictions.sql # ML predictions
│           └── optimal_low_carbon_intervals.sql # Window detection
├── dashboards/
│   ├── carbon-dashboard.html                    # Interactive dashboard
│   └── executive-report.html                    # Executive summary
├── docs/
│   ├── SETUP.md                                 # Installation guide
│   ├── ARCHITECTURE.md                          # System design
│   ├── DATA_SOURCES.md                          # API documentation
│   └── screenshots/                             # Dashboard images
├── connections/
│   └── README.md                                # Connection setup guide
└── scripts/
    └── export_data.py                           # Data export utility
```

## 🚀 Quick Start

### Prerequisites

- [Ascend.io](https://ascend.io) account (free trial available)
- API access (both APIs are free and public):
  - UK Carbon Intensity API (no key required)
  - Open-Meteo API (no key required)

### Installation

1. **Clone this repository:**
```bash
git clone https://github.com/YOUR_USERNAME/carbon-optimization-pipeline.git
cd carbon-optimization-pipeline
```

2. **Import into Ascend:**
   - Create a new Ascend workspace
   - Connect to your Git repository
   - Or manually upload the `flows/` directory

3. **Configure connections:**
   - Set up data plane connection (DuckDB or Snowflake)
   - No external connection credentials needed (APIs are public)

4. **Run the pipeline:**
```bash
# In Ascend UI or via CLI
ascend run carbon_weather_analysis
```

5. **View dashboards:**
   - Open `dashboards/carbon-dashboard.html` in your browser
   - Or deploy to GitHub Pages for live hosting

See [SETUP.md](docs/SETUP.md) for detailed instructions.

## 📈 Dashboards

### Interactive Dashboard
**File:** `dashboards/carbon-dashboard.html`

Features:
- 7-day carbon intensity forecast
- Historical pattern analysis (hour, day, weather)
- Optimal operation window recommendations
- Savings calculations and business impact
- Dark/light mode toggle
- Interactive charts with hover details

### Executive Report
**File:** `dashboards/executive-report.html`

A print-ready, stakeholder-friendly summary including:
- Executive summary with key findings
- 7-day optimal schedule
- Historical pattern analysis
- Quantified business impact
- Strategic recommendations

## 💡 Use Cases

This pipeline can optimize scheduling for:

- **Data Centers**: Batch processing, backups, model training
- **Manufacturing**: Production runs, equipment maintenance
- **EV Charging**: Fleet charging schedules
- **Cloud Computing**: Non-critical workload scheduling
- **Research**: Compute-intensive simulations
- **Cryptocurrency**: Mining operations

## 📊 Sample Insights

### Optimal Schedule for Next Week

| Date | Day | Best Window | Intensity | Savings |
|------|-----|-------------|-----------|---------|
| Feb 3 | Tue | 00:00-04:00 | 121.3 gCO₂/kWh | -20.7 |
| Feb 4 | Wed | 19:00-23:00 | 137.7 gCO₂/kWh | -14.1 |
| Feb 5 | Thu | 00:00-04:00 | 128.5 gCO₂/kWh | -16.8 |
| Feb 6 | Fri | 00:00-04:00 | 115.6 gCO₂/kWh | -25.5 |
| Feb 7 | Sat | 00:00-04:00 | 131.6 gCO₂/kWh | -6.1 |
| Feb 8 | Sun | 19:00-23:00 | 143.1 gCO₂/kWh | -13.5 |
| Feb 9 | Mon | 00:00-04:00 | 141.2 gCO₂/kWh | -10.1 |

### Business Impact Example

For a data center consuming **1,000 kWh per operation**:

- **Random timing**: 141.9 kg CO₂ per operation
- **Optimal timing**: 126.4 kg CO₂ per operation
- **Savings**: 15.5 kg CO₂ per operation (14.6% reduction)

**Weekly impact (100 operations)**: 1,550 kg CO₂ saved  
**Annual impact (5,200 operations)**: 80,600 kg CO₂ saved (80.6 metric tons)

At UK carbon pricing (~£80/tonne), this represents **£6,448 annual savings**.

## 🛠️ Technical Details

### Components

1. **uk_carbon_intensity.py** - Custom Python partitioned reader
   - Fetches 30 days of historical carbon intensity data
   - Daily partitions with automatic retry logic
   - Handles API rate limiting

2. **uk_weather.py** - Custom Python partitioned reader
   - Fetches 30 days of historical weather data
   - Hourly temperature, wind, precipitation, cloud cover
   - London coordinates (representative for UK)

3. **uk_weather_forecast.py** - Forecast reader
   - 7-day weather forecast
   - Used for carbon intensity predictions

4. **weather_carbon_joined.sql** - SQL transform
   - Joins weather and carbon data by timestamp
   - Adds weather categorization (temperature, wind, cloud, precipitation)
   - Materialized as table for downstream analysis

5. **carbon_intensity_predictions.sql** - ML predictions
   - Predicts carbon intensity based on weather patterns
   - Uses historical correlations for training
   - Confidence levels (High/Medium/Low)

6. **optimal_low_carbon_intervals.sql** - Window detection
   - Identifies 4-hour windows with lowest predicted intensity
   - Ranks windows by carbon savings
   - Provides actionable recommendations

### Data Flow

1. **Ingestion**: APIs → Python readers → Raw data
2. **Transformation**: SQL joins → Weather categorization
3. **Analysis**: Aggregations by hour/day/weather
4. **Prediction**: ML model → 7-day forecast
5. **Optimization**: Window detection → Recommendations
6. **Visualization**: Dashboards → Insights

## 📖 Documentation

- [Setup Guide](docs/SETUP.md) - Detailed installation instructions
- [Architecture](docs/ARCHITECTURE.md) - System design and data flow
- [Data Sources](docs/DATA_SOURCES.md) - API documentation and schemas
- [Contributing](CONTRIBUTING.md) - How to contribute

## 🔧 Configuration

### Ascend Project Configuration

**Flow:** `carbon_weather_analysis`

**Connections Required:**
- Data plane connection (DuckDB or Snowflake)
- No external API credentials needed (public APIs)

**Parameters:**
- None required (uses default values)

**Runtime:**
- Recommended: Run daily to keep forecasts fresh
- Execution time: ~5-6 minutes
- Data volume: ~1,500 records per run

## 📸 Screenshots

### Interactive Dashboard
![Dashboard Overview](docs/screenshots/dashboard-overview.png)
![Forecast Chart](docs/screenshots/forecast-chart.png)
![Historical Patterns](docs/screenshots/historical-patterns.png)

### Executive Report
![Executive Summary](docs/screenshots/executive-report.png)

## 🎓 What I Learned

This project taught me:
- **Agentic data engineering** with Ascend.io
- Building **custom Python readers** for API ingestion
- **Partitioned data processing** strategies
- **SQL-based ML predictions** using historical patterns
- Creating **executive-ready visualizations**
- **Weather-carbon correlations** and renewable energy patterns

## 🚀 Future Enhancements

- [ ] Multi-region support (US, EU grids)
- [ ] Real-time alerting for optimal windows
- [ ] Integration with scheduling systems (Airflow, Kubernetes CronJobs)
- [ ] Cost optimization (combine carbon + electricity pricing)
- [ ] Mobile app for notifications
- [ ] API endpoint for programmatic access
- [ ] Historical accuracy tracking

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Ascend.io** - For the incredible Agentic Data & Analytics Bootcamp
- **UK Carbon Intensity API** - For providing free, real-time grid data
- **Open-Meteo** - For comprehensive weather forecasts
- **The open-source community** - For the tools and libraries that made this possible

## 📧 Contact

**Maulik Shah**
- Email: maulik0221@gmail.com
- LinkedIn: [Your LinkedIn Profile]
- GitHub: [@YOUR_USERNAME](https://github.com/YOUR_USERNAME)

## 🌟 Star This Project

If you find this project helpful, please consider giving it a ⭐ on GitHub!

---

**Built with** ❤️ **and** ⚡ **during the Ascend.io Bootcamp**

#DataEngineering #Sustainability #CarbonReduction #MachineLearning #AscendIO