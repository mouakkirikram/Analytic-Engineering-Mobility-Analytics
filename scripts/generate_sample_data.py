"""
generate_sample_data.py - Small fake dataset for tests and CI

Creates CSV files with the same table and column names as the real raw data, so the whole
pipeline (ingestion -> staging -> intermediate -> marts) can run without the private files.

Everything is random but reproducible: the same --seed always gives the same files.
Only the Python standard library is needed.

Usage:
    python scripts/generate_sample_data.py                       # writes to data/sample
    python scripts/data_ingestion.py --raw-dir data/sample --db data/sample.duckdb

The files go to data/sample by default, so your own data/raw is never touched.
"""

import argparse
import csv
import random
from collections import defaultdict
from datetime import date, datetime, time, timedelta
from pathlib import Path

START = date(2025, 8, 1)
END = date(2026, 8, 31)
VAT_RATE = 0.20
N_USERS = 200

# id, home zone, business hub, km, minutes, launch date, launch fare, current fare, fare change date
BUSLINES = [
    ("BL01", "Ain Sebaa", "Casanearshore", 18.5, 45, "2024-09-02", 18, 20, "2026-01-05"),
    ("BL02", "Sidi Moumen", "Sidi Maarouf", 16.0, 40, "2024-09-02", 16, 18, "2026-01-05"),
    ("BL03", "Hay Hassani", "Casablanca Finance City", 8.0, 25, "2025-01-06", 12, 14, "2026-01-05"),
    ("BL04", "Bouskoura", "Maarif", 17.0, 40, "2025-03-03", 20, 22, "2026-02-02"),
    # Launched during the period, so the marts also see a line with fewer months
    ("BL05", "Mohammedia", "Casanearshore", 32.0, 60, "2025-11-03", 25, 27, "2026-05-04"),
]

# zone, zone type, latitude, longitude
ZONES = [
    ("Ain Sebaa", "residential", 33.6090, -7.5380),
    ("Sidi Moumen", "residential", 33.5870, -7.5010),
    ("Hay Hassani", "residential", 33.5700, -7.6800),
    ("Bouskoura", "residential", 33.4490, -7.6480),
    ("Mohammedia", "residential", 33.6860, -7.3830),
    ("Casanearshore", "business", 33.5270, -7.6430),
    ("Sidi Maarouf", "business", 33.5190, -7.6380),
    ("Casablanca Finance City", "business", 33.5660, -7.6590),
    ("Maarif", "business", 33.5820, -7.6330),
]

# Departure number k is driven by the same driver in the morning and in the evening
OUTBOUND_TIMES = [time(6, 45), time(7, 30), time(8, 15), time(12, 30)]
RETURN_TIMES = [time(16, 45), time(17, 30), time(18, 15), time(19, 30)]
WEEKEND_DEPARTURES = [1, 3]

# code, type, value, valid from, valid to, audience, campaign, max uses per user
PROMO_CODES = [
    ("WELCOME20", "percentage", 20, "2025-08-01", "2026-08-31", "new_users", "Welcome offer", 3),
    ("FRIEND10", "fixed_amount", 10, "2025-08-01", "2026-08-31", "referred_users", "Referral program", 2),
    ("RENTREE15", "percentage", 15, "2025-09-01", "2025-09-30", "all_b2c", "Back to work 2025", 4),
    ("RAMADAN25", "percentage", 25, "2026-02-18", "2026-03-19", "all_b2c", "Ramadan 2026", 5),
    # Never valid during the period: checks that an unused code still gets a row
    ("SUMMER24", "fixed_amount", 5, "2024-07-01", "2024-08-31", "all_b2c", "Summer 2024", 2),
]

COMPANIES = [
    ("Atlas Tech", "it_services", 0.15),
    ("Maghreb Assurances", "insurance", 0.10),
    ("Casa Call Center", "outsourcing", 0.20),
]

FIRST_NAMES = ["Amine", "Salma", "Youssef", "Imane", "Mehdi", "Khadija", "Omar", "Hajar", "Anas", "Sara", "Reda", "Nadia"]
LAST_NAMES = ["Alaoui", "Bennani", "Tazi", "El Idrissi", "Berrada", "Chraibi", "Fassi", "Lahlou", "Naciri", "Ziani"]
B2C_CHANNELS = ["word_of_mouth", "referral", "google_search", "instagram", "tiktok", "facebook_ads"]
CANCELLATION_REASONS = ["change_of_plans", "found_alternative", "booked_by_mistake"]


def fmt(value) -> str:
    """Write missing values as an empty cell and timestamps as YYYY-MM-DD HH:MM:SS."""
    if value is None:
        return ""
    if isinstance(value, datetime):
        return value.strftime("%Y-%m-%d %H:%M:%S")
    return str(value)


def write_csv(path: Path, rows: list[dict]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(rows[0].keys())
        writer.writerows([fmt(v) for v in row.values()] for row in rows)


def random_datetime(rng: random.Random, start: date, end: date) -> datetime:
    day = start + timedelta(days=rng.randint(0, (end - start).days))
    return datetime.combine(day, time(rng.randint(7, 22), rng.randint(0, 59), rng.randint(0, 59)))


def phone(rng: random.Random) -> str:
    return f"+2126{rng.randint(10_000_000, 99_999_999)}"


def make_buslines() -> list[dict]:
    return [
        {
            "Busline ID": line_id,
            "Busline Name": f"{zone} - {hub}",
            "Origin Zone": zone,
            "Destination Hub": hub,
            "Distance (km)": km,
            "Typical Duration (min)": minutes,
            "Launch Date": launch,
            "Launch Fare (VAT excl.)": launch_fare,
            "Current Fare (VAT excl.)": current_fare,
            "Fare Change Date": change,
            "Status": "active",
        }
        for line_id, zone, hub, km, minutes, launch, launch_fare, current_fare, change in BUSLINES
    ]


def make_stops() -> list[dict]:
    """Two stops per zone."""
    stops = []
    for zone, zone_type, lat, lon in ZONES:
        for n in (1, 2):
            stops.append(
                {
                    "Stop ID": f"ST{len(stops) + 1:03d}",
                    "Stop Name": f"{zone} stop {n}",
                    "Zone": zone,
                    "Zone Type": zone_type,
                    "Latitude": round(lat + 0.004 * n, 6),
                    "Longitude": round(lon - 0.004 * n, 6),
                }
            )
    return stops


def make_promo_codes() -> list[dict]:
    columns = [
        "Discount Code", "Discount Type", "Discount Value", "Valid From",
        "Valid To", "Target Audience", "Campaign", "Max Uses Per User",
    ]
    return [dict(zip(columns, promo)) for promo in PROMO_CODES]


def make_drivers_and_vehicles(rng: random.Random) -> tuple[list[dict], list[dict], dict]:
    """One driver and one vehicle per line and departure number.

    On the first line, one driver leaves on 31 January 2026 and a new one takes over.
    Also returns the roster: {(busline, departure number): drivers}.
    """
    drivers, vehicles, roster = [], [], defaultdict(list)

    def add(line: dict, k: int, hired: date, left: date | None) -> None:
        n = len(drivers) + 1
        make, model, seats, fuel = rng.choice(
            [("Mercedes", "Sprinter", 17, "diesel"), ("Ford", "Transit", 15, "diesel"), ("Iveco", "eDaily", 16, "electric")]
        )
        acquired = date(rng.randint(2022, 2024), rng.randint(1, 12), 15)
        vehicles.append(
            {
                "Vehicle ID": f"VH{n:03d}",
                "Plate Number": f"{10000 + n * 37}-a-6",
                "Make": make,
                "Model": model,
                "Seats": seats,
                "Fuel Type": fuel,
                "Model Year": acquired.year - rng.randint(0, 2),
                "Acquired Date": acquired,
            }
        )
        driver = {
            "Driver ID": f"DR{n:03d}",
            "First Name": rng.choice(FIRST_NAMES),
            "Last Name": rng.choice(LAST_NAMES),
            "Phone Number": phone(rng),
            "Hire Date": hired,
            "Termination Date": left,
            "Employment Type": rng.choice(["employee", "employee", "partner_operator"]),
            "Home Busline ID": line["Busline ID"],
            "Licence Category": "D",
            "Years of Experience": rng.randint(2, 20),
            "Vehicle ID": f"VH{n:03d}",
            "Status": "inactive" if left else "active",
        }
        drivers.append(driver)
        roster[line["Busline ID"], k].append(driver)

    for line in make_buslines():
        launch = date.fromisoformat(line["Launch Date"])
        for k in range(len(OUTBOUND_TIMES)):
            if line["Busline ID"] == "BL01" and k == 0:
                add(line, k, launch, date(2026, 1, 31))
                add(line, k, date(2026, 2, 1), None)
            else:
                add(line, k, launch, None)
    return drivers, vehicles, roster


def make_customers_and_users(rng: random.Random) -> tuple[list[dict], list[dict]]:
    """35% of users work for a B2B company, the others are B2C (one customer per user)."""
    customers, users = [], []

    def add_customer(customer_type, billing_mode, created_at, company=None, industry=None, contract=None, rate=None):
        customers.append(
            {
                "Customer ID": f"CU{len(customers) + 1:04d}",
                "Customer Type": customer_type,
                "Company Name": company,
                "Industry": industry,
                "Contract Start Date": contract,
                "Contract Discount Rate": rate,
                "Billing Mode": billing_mode,
                "Account Manager": "Nadia Tazi" if company else None,
                "Contracted Employees": 50 if company else None,
                "Created At": created_at,
            }
        )
        return customers[-1]

    companies = [
        add_customer("B2B", "monthly_invoice", datetime(2025, 5, 5, 10), name, industry, date(2025, 6, 1), rate)
        for name, industry, rate in COMPANIES
    ]

    for n in range(1, N_USERS + 1):
        is_b2b = rng.random() < 0.35
        # 40% joined just before the period, the others all along it
        joined = (
            random_datetime(rng, date(2025, 6, 2), START - timedelta(days=1))
            if rng.random() < 0.4
            else random_datetime(rng, START, END - timedelta(days=15))
        )
        customer = (
            rng.choice(companies)
            if is_b2b
            else add_customer("B2C", rng.choice(["pay_per_ride", "pay_per_ride", "prepaid_credit"]), joined)
        )
        first, last = rng.choice(FIRST_NAMES), rng.choice(LAST_NAMES)
        users.append(
            {
                "Customer ID": customer["Customer ID"],
                "User ID": f"US{n:04d}",
                "First Name": first,
                "Last Name": last,
                "Email": f"{first}.{last.replace(' ', '')}{n}@example.com",
                "Phone Number": phone(rng),
                "Date Joined": joined,
                "Home Address": f"{rng.randint(1, 200)} rue {rng.randint(1, 40)}, Casablanca",
                "Work Address": f"{rng.randint(1, 200)} boulevard {rng.randint(1, 40)}, Casablanca",
                "Device": rng.choice(["android", "android", "ios"]),
                "Acquisition Channel": "employer_onboarding" if is_b2b else rng.choice(B2C_CHANNELS),
                "Preferred Language": rng.choice(["fr", "fr", "ar", "en"]),
                "Account Status": rng.choices(["active", "suspended", "deleted"], [94, 3, 3])[0],
            }
        )
    return customers, users


def make_trips(rng: random.Random, vehicles: list[dict], roster: dict) -> dict:
    """All departures of all lines. Returns {(busline, day, direction): trips in time order}."""
    seats = {v["Vehicle ID"]: v["Seats"] for v in vehicles}
    trips, count = defaultdict(list), 0

    for day in (START + timedelta(days=i) for i in range((END - START).days + 1)):
        departures = WEEKEND_DEPARTURES if day.weekday() >= 5 else range(len(OUTBOUND_TIMES))
        for line in BUSLINES:
            line_id, minutes, launch = line[0], line[4], date.fromisoformat(line[5])
            if day < launch:
                continue
            for direction, times in (("outbound", OUTBOUND_TIMES), ("return", RETURN_TIMES)):
                for k in departures:
                    count += 1
                    driver = next(
                        d for d in roster[line_id, k]
                        if d["Hire Date"] <= day and (d["Termination Date"] is None or day <= d["Termination Date"])
                    )
                    scheduled = datetime.combine(day, times[k])
                    # Most buses leave within 3 minutes (on time), some are clearly late
                    delay = min(max(rng.gauss(2, 3), -1), 20)
                    left = scheduled + timedelta(seconds=round(delay * 60))
                    trips[line_id, day, direction].append(
                        {
                            "Trip ID": f"TR{count:06d}",
                            "Busline ID": line_id,
                            "Direction": direction,
                            "Scheduled Departure": scheduled,
                            "Actual Departure": left,
                            "Actual Arrival": left + timedelta(minutes=round(minutes * rng.uniform(0.9, 1.3))),
                            "Driver ID": driver["Driver ID"],
                            "Vehicle ID": driver["Vehicle ID"],
                            "Seats Capacity": seats[driver["Vehicle ID"]],
                            "Seats Booked": 0,  # filled while creating the bookings
                        }
                    )
    return trips


def pick_promo(rng: random.Random, user: dict, booked_at: datetime, uses: dict) -> tuple | None:
    """A code this B2C user may use at booking time, or None."""
    for promo in PROMO_CODES:
        code, _, _, valid_from, valid_to, audience, _, max_uses = promo
        allowed = (
            audience == "all_b2c"
            or (audience == "new_users" and booked_at - user["Date Joined"] <= timedelta(days=30))
            or (audience == "referred_users" and user["Acquisition Channel"] == "referral")
        )
        valid = date.fromisoformat(valid_from) <= booked_at.date() <= date.fromisoformat(valid_to)
        if allowed and valid and uses[user["User ID"], code] < max_uses and rng.random() < 0.5:
            uses[user["User ID"], code] += 1
            return promo
    return None


def make_bookings(rng: random.Random, users, customers, drivers, stops, trips) -> list[dict]:
    customer_by_id = {c["Customer ID"]: c for c in customers}
    driver_names = {d["Driver ID"]: f"{d['First Name']} {d['Last Name']}" for d in drivers}
    stops_by_zone = defaultdict(list)
    for stop in stops:
        stops_by_zone[stop["Zone"]].append(stop)

    bookings, promo_uses = [], defaultdict(int)

    def book(user: dict, line: tuple, day: date, direction: str, k: int, stop_from: dict, stop_to: dict) -> None:
        line_id, zone, hub, _, _, _, launch_fare, current_fare, fare_change = line
        options = trips[line_id, day, direction]
        trip = options[min(k, len(options) - 1)]
        if trip["Seats Booked"] >= trip["Seats Capacity"]:
            return  # bus is full

        customer = customer_by_id[user["Customer ID"]]
        is_b2b = customer["Customer Type"] == "B2B"
        scheduled = trip["Scheduled Departure"] + timedelta(minutes=rng.randint(0, 5))
        booked_at = max(scheduled - timedelta(minutes=rng.randint(60, 5 * 24 * 60)), user["Date Joined"])
        status = rng.choices(["completed", "cancelled", "no_show"], [87, 9, 4])[0]

        # Price: B2B gets the contract discount, B2C may use a promo code
        fare = launch_fare if day < date.fromisoformat(fare_change) else current_fare
        promo = None if is_b2b else pick_promo(rng, user, booked_at, promo_uses)
        discount = 0.0
        if is_b2b:
            discount = fare * customer["Contract Discount Rate"]
        elif promo:
            discount = fare * promo[2] / 100 if promo[1] == "percentage" else min(promo[2], fare)
        discount = round(discount, 2)
        vat = round((fare - discount) * VAT_RATE, 2)

        payment_mode = "invoice" if is_b2b else rng.choice(["card", "card", "cash", "wallet"])
        if status == "cancelled":
            payment_status = "refunded" if payment_mode in ("card", "wallet") else "not_charged"
        else:
            payment_status = "invoiced" if is_b2b else "paid"

        completed, cancelled = status == "completed", status == "cancelled"
        # Half of the cancelled bookings were cancelled before a trip was assigned
        has_trip = not cancelled or rng.random() < 0.5
        if not cancelled:
            trip["Seats Booked"] += 1
        rated = completed and rng.random() < 0.4
        # The passenger gets on between the planned pickup time and a few minutes after the bus left
        pickup_at = max(scheduled, trip["Actual Departure"]) + timedelta(minutes=rng.randint(0, 2)) if completed else None

        bookings.append(
            {
                "Booking ID": f"BK{len(bookings) + 1:06d}",
                "Booked From": f"{user['Device']}_app",
                "Created At": booked_at,
                "Status": status,
                "Cancellation Time": booked_at + (scheduled - booked_at) * rng.random() if cancelled else None,
                "Cancellation Reason": rng.choice(CANCELLATION_REASONS) if cancelled else None,
                "User ID": user["User ID"],
                "First Name": user["First Name"],
                "Last Name": user["Last Name"],
                "Email": user["Email"],
                "Origin Address": user["Home Address"] if direction == "outbound" else user["Work Address"],
                "Destination Address": user["Work Address"] if direction == "outbound" else user["Home Address"],
                "Scheduled Pickup Time": scheduled,
                "Actual Pickup Time": pickup_at,
                "Actual Dropoff Time": trip["Actual Arrival"] if completed else None,
                "Busline id": line_id,
                "Busline name": f"{zone} - {hub}",
                "Trip ID": trip["Trip ID"] if has_trip else None,
                "Ride Direction": direction,
                "Driver ID": trip["Driver ID"] if has_trip else None,
                "Driver": driver_names[trip["Driver ID"]] if has_trip else None,
                "Driver Rating": rng.choices([5, 4, 3, 2, 1], [55, 28, 10, 4, 3])[0] if rated else None,
                "Service Rating": rng.choices([5, 4, 3, 2, 1], [45, 33, 14, 5, 3])[0] if rated else None,
                "Initial Price": f"{fare:.2f}",
                "Discount code": promo[0] if promo else None,
                "Discount Amount": f"{discount:.2f}",
                "VAT (20%)": f"{vat:.2f}",
                "Price (VAT included)": f"{fare - discount + vat:.2f}",
                "Payment Mode": payment_mode,
                "Payment Status": payment_status,
                "Pickup": stop_from["Stop Name"],
                "Pickup Stop ID": stop_from["Stop ID"],
                "Dropoff": stop_to["Stop Name"],
                "Dropoff Stop ID": stop_to["Stop ID"],
            }
        )

    # Habits: each user has one line, two stops, a usual departure and maybe a day they stop riding
    habits = []
    for user in users:
        line = rng.choice(BUSLINES)
        first_day = max(START, user["Date Joined"].date() + timedelta(days=1), date.fromisoformat(line[5]))
        last_day = END if rng.random() < 0.65 else first_day + timedelta(days=rng.randint(0, 200))
        if user["Account Status"] == "active" and rng.random() < 0.05:
            continue  # signed up but never booked
        is_b2b = customer_by_id[user["Customer ID"]]["Customer Type"] == "B2B"
        habits.append(
            {
                "user": user,
                "line": line,
                "first_day": first_day,
                "last_day": last_day,
                "k": rng.choice([0, 1, 1, 2, 3]),
                "home": rng.choice(stops_by_zone[line[1]]),
                "work": rng.choice(stops_by_zone[line[2]]),
                "weekday_rate": rng.uniform(0.3, 0.7) if is_b2b else rng.uniform(0.05, 0.5),
            }
        )

    for day in (START + timedelta(days=i) for i in range((END - START).days + 1)):
        for h in habits:
            rate = h["weekday_rate"] if day.weekday() < 5 else 0.05
            if not h["first_day"] <= day <= h["last_day"] or rng.random() > rate:
                continue
            book(h["user"], h["line"], day, "outbound", h["k"], h["home"], h["work"])
            if rng.random() < 0.85:
                book(h["user"], h["line"], day, "return", h["k"], h["work"], h["home"])
    return bookings


def add_raw_defects(rng: random.Random, bookings: list[dict]) -> list[dict]:
    """Small defects the staging models are supposed to clean: extra spaces, lower case codes, duplicates."""
    result = []
    for booking in bookings:
        booking = dict(booking)
        if rng.random() < 0.01:
            booking["Status"] = f" {booking['Status']} "
        if booking["Discount code"] and rng.random() < 0.1:
            booking["Discount code"] = booking["Discount code"].lower()
        result.append(booking)
        if rng.random() < 0.005:
            result.append(booking)  # exported twice
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate a small fake dataset")
    parser.add_argument("--out-dir", default="data/sample", type=Path)
    parser.add_argument("--seed", default=42, type=int)
    args = parser.parse_args()

    rng = random.Random(args.seed)
    stops = make_stops()
    drivers, vehicles, roster = make_drivers_and_vehicles(rng)
    customers, users = make_customers_and_users(rng)
    trips = make_trips(rng, vehicles, roster)
    bookings = add_raw_defects(rng, make_bookings(rng, users, customers, drivers, stops, trips))

    tables = {
        "buslines": make_buslines(),
        "stops": stops,
        "promo_codes": make_promo_codes(),
        "drivers": drivers,
        "vehicles": vehicles,
        "customers": customers,
        "users": users,
        "trips": [trip for group in trips.values() for trip in group],
    }
    for name, rows in tables.items():
        write_csv(args.out_dir / f"{name}.csv", rows)
        print(f"{name:<12} {len(rows):>6} rows")

    # Bookings: one file per month in a folder, like the real raw data
    by_month = defaultdict(list)
    for booking in bookings:
        by_month[booking["Scheduled Pickup Time"].strftime("%Y_%m")].append(booking)
    for month, rows in by_month.items():
        write_csv(args.out_dir / "bookings" / f"bookings_{month}.csv", rows)
    print(f"{'bookings':<12} {len(bookings):>6} rows in {len(by_month)} files")


if __name__ == "__main__":
    main()
