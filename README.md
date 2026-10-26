# Analytic Engineering : Montpellier TaM Mobility Analytics

An end-to-end analytics engineering project: from raw public transport data to tested dbt models and a dashboard, built to answer real operational questions about Montpellier's tram and bus network.

## 1.Business Context
|||
|---|---|
| **Project**| Montpellier TaM Mobility Analytics |
| **Operator** | TaM Montpellier 3M |
| **Domain** | Urban public transportation |
| **Modes** | Tram and bus |
| **Objective** | Analyze public transport usage and operational performance using historical TaM data |

## 2. Business Problem
How is passenger demand distributed across Montpellier's tram and bus network, over time, by line, by stop and by mode, and what does it tell us about network utilization and service performance?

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
- Total trips / validations / passengers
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

### 3.4 Bus vs Tram
How does usage differ between the two modes?
- Share of total network demand by mode
- Average daily demand per line, by mode
- Weekday/weekend and peak-hour profiles by mode
- Demand trend over time, by mode

### 3.5 Network utilization
!!!!

## 4. Stakeholders
| Stakeholder | What they want to know |
|---|---|
| **Operations team** | Which lines are busy? When do peaks occur? Which stops are heavily used? Where might operational attention be needed? |
| **Management** | Overall network performance, trends, comparisons between modes, high level KPIs |
| **Planning / Supply team** | Demand patterns, geographic concentration, changes over time, potential areas for future service planning |
 
---
## 5. Data Grain
-- After exploring the data 

## 6. Architecture
<img width="515" height="763" alt="architecture" src="https://github.com/user-attachments/assets/674d7673-2d7b-4851-86e7-a5ea0ecbc2c8" />

## 7. Data Model
## 8. KPIs
## 9. How to Run
