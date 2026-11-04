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
How well is the network used?
- Bookings per line and per driver
- Busiest periods vs periods of low usage
- Lines or time slots with low demand relative to supply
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
| **Planning / Supply team** | Demand patterns, geographic concentration, changes over time, potential areas for future service planning |

---
## 5. Data Grain
-- After exploring the data 
| Table | One row | Primary key |
| --- |---|---|
| ***bookings*** | One seat booked by one user for one direction of travel. A round trip is 2 rows. | <mark>Booking ID</mark>|
| <mark>bookings</mark> | One seat booked by one user for one direction of travel. A round trip is 2 rows. | 'Booking ID'|
| ***trips*** | One physical departure: busline + direction + departure time + vehicle. | <mark>Trip ID</mark>|
| ***customers*** | One seat booked by one user for one direction of travel. A round trip is 2 rows. | <mark>Booking ID</mark>|
| ***vehicles*** | One seat booked by one user for one direction of travel. A round trip is 2 rows. | <mark>Booking ID</mark>|
| ***buslines*** | One seat booked by one user for one direction of travel. A round trip is 2 rows. | <mark>Booking ID</mark>|
| ***stops*** | One seat booked by one user for one direction of travel. A round trip is 2 rows. | <mark>Booking ID</mark>|
| ***promo_codes*** | One seat booked by one user for one direction of travel. A round trip is 2 rows. | <mark>Booking ID</mark>|


## 6. Architecture
<img width="515" height="763" alt="architecture" src="https://github.com/user-attachments/assets/674d7673-2d7b-4851-86e7-a5ea0ecbc2c8" />

## 7. Data Model
## 8. KPIs
## 9. How to Run
