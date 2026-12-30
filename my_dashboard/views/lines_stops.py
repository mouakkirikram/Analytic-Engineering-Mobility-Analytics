import plotly.express as px
import streamlit as st

st.title("Lines and stops")

revenue = st.session_state["revenue"]
stops = st.session_state["stops"]
selected_line = st.session_state["selected_line"]

# Ranking: compare the bus lines
if selected_line == "All":
    by_line = revenue.groupby("busline_name", as_index=False)[["net_revenue", "count_billed_bookings"]].sum()
    by_line["revenue_per_booking"] = by_line["net_revenue"] / by_line["count_billed_bookings"]

    st.subheader("Net revenue by line (MAD)")
    fig = px.bar(by_line.sort_values("net_revenue"), x="net_revenue", y="busline_name", orientation="h",
                 labels={"net_revenue": "Net revenue (MAD)", "busline_name": ""})
    st.plotly_chart(fig)

    st.subheader("Net revenue per booking by line (MAD)")
    fig = px.bar(by_line.sort_values("revenue_per_booking"), x="revenue_per_booking", y="busline_name", orientation="h",
                 labels={"revenue_per_booking": "MAD per paid booking", "busline_name": ""})
    st.plotly_chart(fig)

# Map: passengers by stop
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
    hover_data={"latitude": False, "longitude": False},
    labels={"count_passengers": "Passengers", "zone_type": "Zone type"},
    zoom=9,
    center={"lat": by_stop["latitude"].mean(), "lon": by_stop["longitude"].mean()},
    #map_style="open-street-map",
    map_style="carto-positron",
)
st.plotly_chart(fig)