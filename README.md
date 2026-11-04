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

---
## 5. Data Grain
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


## 6. Architecture
<img width="772" height="1144" alt="image" src="https://github.com/user-attachments/assets/44290631-795b-408f-bbf4-9e619f5c78c0" />


## 7. Data Model
## 8. KPIs
## 9. How to Run
