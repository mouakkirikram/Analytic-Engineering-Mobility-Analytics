import plotly.express as px
import streamlit as st

st.title("Riders")

riders = st.session_state["riders"]
retention = st.session_state["retention"]

# Riders: new and returning
by_rider_type = riders.groupby(["month_ride", "rider_type"], as_index=False)["count_riders"].sum()

st.subheader("New and returning riders per month")
st.caption("All lines. A rider is a user with at least one completed ride in the month.")
fig = px.bar(by_rider_type, x="month_ride", y="count_riders", color="rider_type",
             labels={"month_ride": "", "count_riders": "Riders", "rider_type": "Rider type"})
st.plotly_chart(fig)

# Retention: do new riders come back?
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