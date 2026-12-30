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
col1, col2, col3, col4, col5 = st.columns(5)
col1.metric("Bookings", f"{total_bookings:,}", border=True)
col2.metric("Completion rate", f"{completion_rate:.1%}", border=True)
col3.metric("Cancellation rate", f"{cancellation_rate:.1%}", border=True)
col4.metric("Net revenue (MAD)", f"{net_revenue:,.0f}", border=True)
col5.metric("Bus fill rate", f"{fill_rate:.1%}", border=True, help="All customer types, whole months")

# Chart: bookings per month
bookings["month"] = bookings["date_ride"].dt.to_period("M").dt.to_timestamp()
monthly = bookings.groupby("month", as_index=False)["count_bookings"].sum()

st.subheader("Bookings per month")
fig = px.line(monthly, x="month", y="count_bookings", markers=True, labels={"month": "", "count_bookings": "Bookings"})
fig.update_yaxes(rangemode="tozero")
st.plotly_chart(fig)

left, right = st.columns(2)

# Chart: B2B and B2C bookings per month
by_type = bookings.groupby(["month", "customer_type"], as_index=False)["count_bookings"].sum()

with left:
    st.subheader("Bookings by customer type")
    fig = px.bar(
        by_type,
        x="month",
        y="count_bookings",
        color="customer_type",
        labels={"month": "", "count_bookings": "Bookings", "customer_type": "Customer type"},
    )
    st.plotly_chart(fig)

# Chart: net revenue per month
revenue["month"] = revenue["date_ride"].dt.to_period("M").dt.to_timestamp()
monthly_revenue = revenue.groupby("month", as_index=False)["net_revenue"].sum()

with right:
    st.subheader("Net revenue (MAD)")
    fig = px.bar(monthly_revenue, x="month", y="net_revenue", labels={"month": "", "net_revenue": "Net revenue (MAD)"})
    st.plotly_chart(fig)