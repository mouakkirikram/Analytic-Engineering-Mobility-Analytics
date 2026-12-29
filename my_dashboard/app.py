import pandas as pd
import streamlit as st
import plotly.express as px

st.title("My mobility dashboard")

# 1. Load one mart
bookings = pd.read_csv("data/data_output/mart_bookings_kpis_daily.csv", parse_dates=["date_ride"])
revenue = pd.read_csv("data/data_output/mart_revenue_daily.csv", parse_dates=["date_ride"])
buslines = pd.read_csv("data/data_output/mart_busline_monthly_performance.csv", parse_dates=["month_ride"])
stops = pd.read_csv("data/data_output/mart_stops_monthly.csv", parse_dates=["month_ride"])
riders = pd.read_csv("data/data_output/mart_users_kpis_monthly.csv", parse_dates=["month_ride"])
retention = pd.read_csv("data/data_output/mart_users_retention_monthly.csv", parse_dates=["month_first_ride"])

# Filters
st.sidebar.header("Filters")

line_names = ["All", *sorted(bookings["busline_name"].unique())]
selected_line = st.sidebar.selectbox("Bus line", line_names)
if selected_line != "All":
    bookings = bookings[bookings["busline_name"] == selected_line]
    revenue = revenue[revenue["busline_name"] == selected_line]
    buslines = buslines[buslines["busline_name"] == selected_line]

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

stops = stops[stops["month_ride"].between(start.replace(day=1), end)]

riders = riders[riders["month_ride"].between(start.replace(day=1), end)]
retention = retention[retention["month_first_ride"].between(start.replace(day=1), end)]
if customer_type != "All":
    riders = riders[riders["customer_type"] == customer_type]
    retention = retention[retention["customer_type"] == customer_type]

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

# 8. Ranking: compare the bus lines
if selected_line == "All":
    by_line = revenue.groupby("busline_name", as_index=False)[["net_revenue", "count_billed_bookings"]].sum()
    by_line["revenue_per_booking"] = by_line["net_revenue"] / by_line["count_billed_bookings"]

    st.subheader("Net revenue by line (MAD)")
    fig = px.bar(by_line.sort_values("net_revenue"), x="net_revenue", y="busline_name", orientation="h")
    st.plotly_chart(fig)

    st.subheader("Net revenue per booking by line (MAD)")
    fig = px.bar(by_line.sort_values("revenue_per_booking"), x="revenue_per_booking", y="busline_name", orientation="h")
    st.plotly_chart(fig)

# 9. Map: passengers by stop
by_stop = stops.groupby(["stop_name", "zone_type", "latitude", "longitude"], as_index=False)["count_passengers"].sum()

st.subheader("Passengers by stop")
st.caption("All lines and customer types, whole months. Each ride counts twice: at pickup and at dropoff.")
fig = px.scatter_map(
    by_stop,
    lat="latitude",
    lon="longitude",
    size="count_passengers",
    color="zone_type",
    color_discrete_map={"residential": "orange", "business": "blue"},
    hover_name="stop_name",
    zoom=9,
    center={"lat": by_stop["latitude"].mean(), "lon": by_stop["longitude"].mean()},
    #map_style="open-street-map",
    map_style="carto-positron",
)
st.plotly_chart(fig)
# 10. Riders: new and returning
by_rider_type = riders.groupby(["month_ride", "rider_type"], as_index=False)["count_riders"].sum()

st.subheader("New and returning riders per month")
st.caption("All lines. A rider is a user with at least one completed ride in the month.")
fig = px.bar(by_rider_type, x="month_ride", y="count_riders", color="rider_type")
st.plotly_chart(fig)

# 11. Retention: do new riders come back?
cohorts = retention.groupby(["month_first_ride", "months_since_first_ride"], as_index=False)[
    ["count_retained_riders", "count_cohort_riders"]
].sum()
cohorts["retention_rate"] = cohorts["count_retained_riders"] / cohorts["count_cohort_riders"]

table = cohorts.pivot(index="month_first_ride", columns="months_since_first_ride", values="retention_rate")
table.index = table.index.strftime("%b %Y")

st.subheader("Retention by month of first ride")
st.caption("All lines.")
fig = px.imshow(
    table,
    text_auto=".0%",
    aspect="auto",
    zmin=0,
    zmax=1,
    color_continuous_scale="Blues",
    labels={"x": "Months since first ride", "y": "First ride", "color": "Retention"},
)
st.plotly_chart(fig)