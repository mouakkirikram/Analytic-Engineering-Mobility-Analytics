# Analytics Engineering: Mobility On Demand

An end-to-end analytics engineering project: from raw on-demand transport data to tested dbt models and a dashboard, built to answer real operational questions about a Casablanca on-demand mobility network.

**Stack:** Python · DuckDB · dbt · SQLFluff · GitHub Actions · Streamlit · Plotly

> **Note**: this project uses synthetic data that simulates a Casablanca on-demand shared-bus application (home/work rides). No real operator data is used.

## Contents
- [Business context](#business-context)
- [Business questions](#business-questions)
- [Architecture](#architecture)
- [Data model](#data-model)
- [Dashboard](#dashboard)
- [KPIs](#kpis)
- [How to run](#how-to-run)
- [Limits and next steps](#limits-and-next-steps)

## Business context
|||
|---|---|
| **Project**| Mobility On Demand Analytics |
| **Operator** | Casablanca on-demand shared-bus app (synthetic, fictional) |
| **Domain** | Urban on-demand transportation |
| **Modes** | Shared bus (home/work rides) |
| **Users** | B2C and B2B |
| **Objective** | Analyze ride demand and operational performance using synthetic booking data (Aug 2025 – Aug 2026) |

**Problem:** how is passenger demand distributed across Casablanca's on-demand bus network, over time, by line, by stop and by user type, and what does it tell us about network utilization and service performance?

### Stakeholders
| Stakeholder | What they want to know |
|---|---|
| **Operations team** | Which lines are busy? When do peaks occur? Which stops are heavily used? Where might operational attention be needed? |
| **Management** | Overall network performance, trends, comparisons between user types, high level KPIs |
| **Supply team** | Demand patterns, geographic concentration, changes over time, potential areas for future service planning |

## Business questions
✅ answered in the dashboard · 🟡 partly answered · 🔜 planned

| Topic | Question | Status | Where |
|---|---|---|---|
| **Demand over time** | Daily, weekly and monthly demand | 🟡 Monthly only | Overview |
| | Day of week, hour of day, weekday vs weekend | 🔜 | |
| | Holidays | 🔜 Needs a holiday calendar | |
| **Line performance** | Total bookings and demand trend per line | ✅ | Overview, with the bus line filter |
| | Average daily demand, weekday vs weekend, share of network demand | 🔜 | |
| **Stop performance** | Demand by stop | ✅ | Lines and stops |
| | Busiest and least used stops | 🟡 On the map, not ranked | Lines and stops |
| | Changes over time by stop | 🟡 With the period filter | Lines and stops |
| | Demand by line and stop | 🔜 | |
| **B2C vs B2B** | Share of demand and trend by customer type | ✅ | Overview |
| | Bookings per user, weekday/weekend and peak-hour profiles | 🔜 | |
| **Network utilization** | Bus fill rate, overall and by line | ✅ | Overview, with the bus line filter |
| | Busiest and quietest periods | 🟡 By month | Overview |
| | Fill rate by hour and by day of week | 🔜 Needs a new mart | |
| | Bookings per driver | 🔜 | |
| **Revenue** | Net revenue per month, overall and by line | ✅ | Overview, with the bus line filter |
| | Lines that earn the most, in total and per booking | ✅ | Lines and stops |
| | Cost and use of promo codes | 🔜 | |
| **Rider retention** | New and returning riders per month | ✅ | Riders |
| | Share of new riders who come back in the following months | ✅ | Riders |
| | New riders who ride again within 7 and 30 days | 🔜 | |

## Architecture
<img width="772" height="1144" alt="Project architecture" src="https://github.com/user-attachments/assets/44290631-795b-408f-bbf4-9e619f5c78c0" />

## Data model

### Source data
Source tables as delivered, before any dbt transformation.

<details>
<summary>Show the entity relationship diagram</summary>

```mermaid
erDiagram
  CUSTOMERS ||--|{ USERS : "bills"
  USERS ||--o{ BOOKINGS : "makes"
  BUSLINES ||--o{ BOOKINGS : "serves"
  BUSLINES ||--o{ TRIPS : "runs"
  BUSLINES ||--o{ DRIVERS : "home line"
  TRIPS |o--o{ BOOKINGS : "carries"
  DRIVERS ||--o{ TRIPS : "drives"
  VEHICLES ||--o{ TRIPS : "used in"
  VEHICLES ||--|| DRIVERS : "assigned to"
  STOPS ||--o{ BOOKINGS : "pickup or dropoff"
  PROMO_CODES |o--o{ BOOKINGS : "discounts"

  CUSTOMERS {
    string customer_id PK
    string customer_type "B2C or B2B"
    string company_name
    string industry
    date contract_start_date
    decimal contract_discount_rate
    string billing_mode
    string account_manager
    int contracted_employees
    timestamp created_at
  }
  USERS {
    string user_id PK
    string customer_id FK
    string first_name
    string last_name
    string email
    string phone_number
    timestamp date_joined
    string home_address
    string work_address
    string device
    string acquisition_channel
    string preferred_language
    string account_status
  }
  BOOKINGS {
    string booking_id PK
    string booked_from
    timestamp created_at
    string status
    timestamp cancellation_time
    string cancellation_reason
    string user_id FK
    string first_name
    string last_name
    string email
    string origin_address
    string destination_address
    timestamp scheduled_pickup_time
    timestamp actual_pickup_time
    timestamp actual_dropoff_time
    string busline_id FK
    string busline_name
    string trip_id FK
    string ride_direction
    string driver_id "copy of trips.driver_id"
    string driver "full name"
    int driver_rating
    int service_rating
    decimal initial_price
    string discount_code FK
    decimal discount_amount
    decimal vat_20pct "VAT 20%"
    decimal price_vat_included "Price VAT included"
    string payment_mode
    string payment_status
    string pickup "stop name"
    string pickup_stop_id FK
    string dropoff "stop name"
    string dropoff_stop_id FK
  }
  BUSLINES {
    string busline_id PK
    string busline_name
    string origin_zone
    string destination_hub
    decimal distance_km
    int typical_duration_min
    date launch_date
    decimal launch_fare_vat_excl
    decimal current_fare_vat_excl
    date fare_change_date
    string status
  }
  TRIPS {
    string trip_id PK
    string busline_id FK
    string direction
    timestamp scheduled_departure
    timestamp actual_departure
    timestamp actual_arrival
    string driver_id FK
    string vehicle_id FK
    int seats_capacity
    int seats_booked
  }
  DRIVERS {
    string driver_id PK
    string first_name
    string last_name
    string phone_number
    date hire_date
    date termination_date
    string employment_type
    string home_busline_id FK
    string licence_category
    int years_of_experience
    string vehicle_id FK
    string status
  }
  VEHICLES {
    string vehicle_id PK
    string plate_number
    string make
    string model
    int seats
    string fuel_type
    int model_year
    date acquired_date
  }
  STOPS {
    string stop_id PK
    string stop_name
    string zone
    string zone_type
    decimal latitude
    decimal longitude
  }
  PROMO_CODES {
    string discount_code PK
    string discount_type
    decimal discount_value
    date valid_from
    date valid_to
    string target_audience
    string campaign
    int max_uses_per_user
  }
```

</details>

### Data grain
| Table | Grain (one row = …) | Primary key |
|---|---|---|
| ***bookings*** | One seat booked by one user for one direction of travel (a round trip = 2 rows) | `Booking ID` |
| ***trips*** | One physical departure: busline + direction + departure time + vehicle | `Trip ID` |
| ***users*** | One rider account | `User ID` |
| ***customers*** | One billing account: one per B2C user, one per B2B company | `Customer ID` |
| ***drivers*** | One driver | `Driver ID` |
| ***vehicles*** | One vehicle, assigned to one driver | `Vehicle ID` |
| ***buslines*** | One line, covering both directions | `Busline ID` |
| ***stops*** | One physical stop (2 per residential zone, 2 per business hub) | `Stop ID` |
| ***promo_codes*** | One discount code | `Discount Code` |

### dbt models
Raw CSV files are loaded into DuckDB as text, then dbt transforms them in three layers:

| Layer | Models | Role |
|---|---|---|
| Staging | 9 views | One per source table: rename columns, fix data types, remove duplicate bookings |
| Intermediate | 3 | Bookings, trips and users enriched with their related tables |
| Marts | 17, exported to CSV | One table per business need, ready for the dashboard |

I chose one mart per business need instead of a star schema, because each dashboard chart can read a table that already has the right grain.

| Topic | Marts |
|---|---|
| Bookings | `mart_bookings_kpis_daily`, `mart_peak_hour_demand` |
| Bus lines | `mart_busline_weekly_performance`, `mart_busline_monthly_performance` |
| Stops | `mart_stops_monthly`, `mart_stop_pairs_monthly` |
| Users | `mart_users_kpis_weekly`, `mart_users_kpis_monthly`, `mart_new_users_activation_weekly`, `mart_new_users_activation_monthly`, `mart_users_retention_monthly` |
| Revenue | `mart_revenue_daily`, `mart_revenue_busline_monthly` |
| Promo codes | `mart_promo_codes_performance`, `mart_promo_usage_monthly` |
| Drivers | `mart_drivers_monthly`, `mart_drivers_performance` |

## Dashboard
Built with Streamlit on top of the dbt marts. The period, bus line and customer type filters stay the same from one page to the next. When a mart does not contain a filter's column, the page says so.

### Overview
How many bookings, how much revenue, and how full are the buses?

![Overview page](docs/images/overview.png)

### Lines and stops
Which lines earn the most, and where do passengers get on and off?

![Lines and stops page](docs/images/lines_stops.png)

### Riders
Is the service gaining new riders, and do they come back?

![Riders page](docs/images/riders.png)

## KPIs
| KPI | Definition |
|---|---|
| Completion rate | Completed bookings / all bookings |
| Cancellation rate | Cancelled bookings / all bookings |
| No-show rate | No-show bookings / all bookings |
| Bus fill rate | Seats booked / seats available |
| On-time rate | Trips leaving at most 3 minutes late / all trips |
| Net revenue | Paid and invoiced bookings, after discount, without VAT (MAD) |
| Active riders | Users with at least one completed ride in the period |
| Retention rate | Riders who rode again N months after their first month / riders who started that month |

The no-show and on-time rates are calculated in the marts but are not on the dashboard yet.

## How to run
The project data is not in the repository. A script creates a small sample dataset so that anyone can run the project.

```bash
# 1. Install (on Windows, activate with .venv\Scripts\Activate.ps1)
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 2. Prepare dbt
cp profiles.example.yml profiles.yml
mkdir -p data/data_output
dbt deps

# 3. Create the sample data and load it into DuckDB
python scripts/generate_sample_data.py
python scripts/data_ingestion.py --raw-dir data/sample

# 4. Build and test all the models
dbt build

# 5. Open the dashboard
python -m streamlit run my_dashboard/app.py
```

To use your own files, put the CSVs in `data/raw` and run `python scripts/data_ingestion.py` instead of step 3. Do not load both datasets into the same DuckDB file, or their rows will be mixed.

## Limits and next steps
- The data is synthetic, so the results do not describe a real operator.
- August 2025 is the first month of data, so all its riders count as new.
- Next: a "Demand patterns" page with day of week, hour of day and weekday vs weekend.
- Demand on holidays needs a holiday calendar in dbt.
- Fill rate by hour and by day of week needs a new mart built from `int_trips_enriched`.