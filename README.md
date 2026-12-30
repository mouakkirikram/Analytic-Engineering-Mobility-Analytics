# Analytic Engineering : Mobility On Demand Data Analytics

An end-to-end analytics engineering project: from raw on-demand transport data to tested dbt models and a dashboard, built to answer real operational questions about a Casablanca mobility on-demand network.
> **Note**: this project uses synthetic data that simulates a Casablanca on-demand shared-bus application (home/work rides). No real operator data is used.

## 1.Business Context
|||
|---|---|
| **Project**| Mobility On Demand Analytics |
| **Operator** | Casablanca on-demand shared-bus app (synthetic, fictional) |
| **Domain** | Urban on-demand transportation |
| **Modes** | Shared bus (home/work rides) |
| **Users** | B2C and B2B |
| **Objective** | Analyze ride demand and operational performance using synthetic booking data (Aug 2025 – Aug 2026) |

## 2. Business Problem
How is passenger demand distributed across Casablanca's on-demand bus network, over time, by line, by stop and by user type, and what does it tell us about network utilization and service performance?

## 3. Business Questions

### 3.1 Demand over time
How does demand evolve across different time scales?
 
- Daily, weekly and monthly demand
- Day of week
- Hour of day 
- Weekday vs weekend
- Holidays  

### 3.2 Line performance
Which lines generate the most demand? For each line:
- Total bookings / passengers
- Average daily demand
- Demand trend over time
- Weekday vs weekend demand
- Share of total network demand
### 3.3 Stop performance
Where is passenger activity concentrated?
- Busiest and least used stops
- Demand by stop
- Demand by line and stop
- Temporal patterns by stop
### 3.4 B2C vs B2B
How does usage differ between the two user types?
- Share of total network demand by user type
- Average bookings per user, by user type
- Weekday/weekend and peak-hour profiles by user type
- Demand trend over time, by user type
### 3.5 Network utilization
How well is the network used, and how full are the buses?
- Bus fill rate (booked seats / available seats), overall and by line
- Fill rate by hour of day, day of week and weekday vs weekend
- Bookings per line and per driver
- Busiest periods vs periods of low usage
## 4. Stakeholders
| Stakeholder | What they want to know |
|---|---|
| **Operations team** | Which lines are busy? When do peaks occur? Which stops are heavily used? Where might operational attention be needed? |
| **Management** | Overall network performance, trends, comparisons between user types, high level KPIs |
| **Supply team** | Demand patterns, geographic concentration, changes over time, potential areas for future service planning |

## 5. Architecture
<img width="772" height="1144" alt="image" src="https://github.com/user-attachments/assets/44290631-795b-408f-bbf4-9e619f5c78c0" />

## 6. Data Model
### 6.1 Source data
**Entity relationship Diagramm :** Source system tables as delivered, before any dbt transformation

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

### 6.2 Data Grain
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

### 6.3 Analytics model star schema (fct / dim) once I'll have it
## 7. KPIs
## 8. How to Run

## Dashboard
Built with Streamlit on top of the dbt marts.

### Overview
![Overview page](docs/images/overview.png)

### Lines and stops
![Lines and stops page](docs/images/lines_stops.png)

### Riders
![Riders page](docs/images/riders.png)
