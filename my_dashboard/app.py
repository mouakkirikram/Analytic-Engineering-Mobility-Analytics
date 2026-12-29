import pandas as pd
import streamlit as st
import plotly.express as px

st.set_page_config(page_title="Casablanca Mobility", page_icon="🚌", layout="wide")

# 1. Load one mart
bookings = pd.read_csv("data/data_output/mart_bookings_kpis_daily.csv", parse_dates=["date_ride"])
revenue = pd.read_csv("data/data_output/mart_revenue_daily.csv", parse_dates=["date_ride"])
buslines = pd.read_csv("data/data_output/mart_busline_monthly_performance.csv", parse_dates=["month_ride"])
stops = pd.read_csv("data/data_output/mart_stops_monthly.csv", parse_dates=["month_ride"])
riders = pd.read_csv("data/data_output/mart_users_kpis_monthly.csv", parse_dates=["month_ride"])
retention = pd.read_csv("data/data_output/mart_users_retention_monthly.csv", parse_dates=["month_first_ride"])

# Filters
st.sidebar.header("Filters")

first_day = bookings["date_ride"].min().date()
last_day = bookings["date_ride"].max().date()
period = st.sidebar.date_input("Period", value=(first_day, last_day), min_value=first_day, max_value=last_day)
if len(period) < 2:
    st.info("Choose an end date.")
    st.stop()

bookings = bookings[bookings["date_ride"].between(pd.Timestamp(period[0]), pd.Timestamp(period[1]))]

line_names = ["All", *sorted(bookings["busline_name"].unique())]
selected_line = st.sidebar.selectbox("Bus line", line_names)
if selected_line != "All":
    bookings = bookings[bookings["busline_name"] == selected_line]
    revenue = revenue[revenue["busline_name"] == selected_line]
    buslines = buslines[buslines["busline_name"] == selected_line]

customer_type = st.sidebar.selectbox("Customer type", ["All", "B2B", "B2C"])
if customer_type != "All":
    bookings = bookings[bookings["customer_type"] == customer_type]

if bookings.empty:
    st.warning("No bookings for these filters.")
    st.stop()


# 2. Same filters on the other marts
start, end = pd.Timestamp(period[0]), pd.Timestamp(period[1])
revenue = revenue[revenue["date_ride"].between(start, end)]

if customer_type != "All":
    revenue = revenue[revenue["customer_type"] == customer_type]

buslines = buslines[buslines["month_ride"].between(start.replace(day=1), end)]
stops = stops[stops["month_ride"].between(start.replace(day=1), end)]
riders = riders[riders["month_ride"].between(start.replace(day=1), end)]
retention = retention[retention["month_first_ride"].between(start.replace(day=1), end)]

if customer_type != "All":
    riders = riders[riders["customer_type"] == customer_type]
    retention = retention[retention["customer_type"] == customer_type]

# 3. Share the filtered marts with the pages
st.session_state["bookings"] = bookings
st.session_state["revenue"] = revenue
st.session_state["buslines"] = buslines
st.session_state["stops"] = stops
st.session_state["riders"] = riders
st.session_state["retention"] = retention
st.session_state["selected_line"] = selected_line

# 4. Pages
pages = [
    st.Page("views/overview.py", title="Overview", icon="🏠"),
    st.Page("views/lines_stops.py", title="Lines and stops", icon="🚌"),
    st.Page("views/riders.py", title="Riders", icon="👥"),
]
st.navigation(pages).run()