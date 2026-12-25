import pandas as pd
import streamlit as st
import plotly.express as px

st.title("My mobility dashboard")

# 1. Load one mart
bookings = pd.read_csv("data/data_output/mart_bookings_kpis_daily.csv", parse_dates=["date_ride"])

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

# 2. Look at it
st.dataframe(bookings.head(20))

# 3. Calculate
total_bookings = bookings["count_bookings"].sum()
completed = bookings["count_completed_bookings"].sum()
completion_rate = completed / total_bookings

# 4. Show the KPIs
left, right = st.columns(2)
left.metric("Bookings", f"{total_bookings:,}")
right.metric("Completion rate", f"{completion_rate:.1%}")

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