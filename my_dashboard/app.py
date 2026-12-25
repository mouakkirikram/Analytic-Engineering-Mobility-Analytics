import pandas as pd
import streamlit as st
import plotly.express as px

st.title("My mobility dashboard")

# 1. Load one mart
bookings = pd.read_csv("data/data_output/mart_bookings_kpis_daily.csv", parse_dates=["date_ride"])
revenue = pd.read_csv("data/data_output/mart_revenue_daily.csv", parse_dates=["date_ride"])
buslines = pd.read_csv("data/data_output/mart_busline_monthly_performance.csv", parse_dates=["month_ride"])

# Filters
st.sidebar.header("Filters")

first_day = bookings["date_ride"].min().date()
last_day = bookings["date_ride"].max().date()
period = st.sidebar.date_input("Period", value=(first_day, last_day), min_value=first_day, max_value=last_day)
if len(period) < 2:
    st.info("Choose an end date.")
    st.stop()
bookings = bookings[bookings["date_ride"].between(pd.Timestamp(period[0]), pd.Timestamp(period[1]))]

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

# 3. Calculate
total_bookings = bookings["count_bookings"].sum()
completion_rate = bookings["count_completed_bookings"].sum() / total_bookings
cancellation_rate = bookings["count_cancelled_bookings"].sum() / total_bookings
net_revenue = revenue["net_revenue"].sum()
fill_rate = buslines["total_seats_booked"].sum() / buslines["total_seats_capacity"].sum()

# 4. Show the KPIs
col1, col2, col3 = st.columns(3)
col1.metric("Bookings", f"{total_bookings:,}")
col2.metric("Completion rate", f"{completion_rate:.1%}")
col3.metric("Cancellation rate", f"{cancellation_rate:.1%}")

col4, col5 = st.columns(2)
col4.metric("Net revenue (MAD)", f"{net_revenue:,.0f}")
col5.metric("Bus fill rate", f"{fill_rate:.1%}", help="All customer types, whole months")

# 5. Chart: bookings per month
bookings["month"] = bookings["date_ride"].dt.to_period("M").dt.to_timestamp()
monthly = bookings.groupby("month", as_index=False)["count_bookings"].sum()

st.subheader("Bookings per month")
fig = px.line(monthly, x="month", y="count_bookings", markers=True)
fig.update_yaxes(rangemode="tozero")
st.plotly_chart(fig)

# 6. Chart: B2B and B2C bookings per month
by_type = bookings.groupby(["month", "customer_type"], as_index=False)["count_bookings"].sum()

st.subheader("Bookings per month by customer type")
fig = px.bar(by_type, x="month", y="count_bookings", color="customer_type")
st.plotly_chart(fig)

# 7. Chart: net revenue per month
revenue["month"] = revenue["date_ride"].dt.to_period("M").dt.to_timestamp()
monthly_revenue = revenue.groupby("month", as_index=False)["net_revenue"].sum()

st.subheader("Net revenue per month (MAD)")
fig = px.bar(monthly_revenue, x="month", y="net_revenue")
st.plotly_chart(fig)