import plotly.express as px
import streamlit as st

st.title("Overview")

bookings = st.session_state["bookings"]
revenue = st.session_state["revenue"]
buslines = st.session_state["buslines"]

# Calculate
total_bookings = bookings["count_bookings"].sum()
completion_rate = bookings["count_completed_bookings"].sum() / total_bookings
cancellation_rate = bookings["count_cancelled_bookings"].sum() / total_bookings
net_revenue = revenue["net_revenue"].sum()
fill_rate = buslines["total_seats_booked"].sum() / buslines["total_seats_capacity"].sum()

# Show the KPIs
col1, col2, col3 = st.columns(3)
col1.metric("Bookings", f"{total_bookings:,}")
col2.metric("Completion rate", f"{completion_rate:.1%}")
col3.metric("Cancellation rate", f"{cancellation_rate:.1%}")

col4, col5 = st.columns(2)
col4.metric("Net revenue (MAD)", f"{net_revenue:,.0f}")
col5.metric("Bus fill rate", f"{fill_rate:.1%}", help="All customer types, whole months")

# Chart: bookings per month
bookings["month"] = bookings["date_ride"].dt.to_period("M").dt.to_timestamp()
monthly = bookings.groupby("month", as_index=False)["count_bookings"].sum()

st.subheader("Bookings per month")
fig = px.line(monthly, x="month", y="count_bookings", markers=True)
fig.update_yaxes(rangemode="tozero")
st.plotly_chart(fig)

# Chart: B2B and B2C bookings per month
by_type = bookings.groupby(["month", "customer_type"], as_index=False)["count_bookings"].sum()

st.subheader("Bookings per month by customer type")
fig = px.bar(by_type, x="month", y="count_bookings", color="customer_type")
st.plotly_chart(fig)

# Chart: net revenue per month
revenue["month"] = revenue["date_ride"].dt.to_period("M").dt.to_timestamp()
monthly_revenue = revenue.groupby("month", as_index=False)["net_revenue"].sum()

st.subheader("Net revenue per month (MAD)")
fig = px.bar(monthly_revenue, x="month", y="net_revenue")
st.plotly_chart(fig)