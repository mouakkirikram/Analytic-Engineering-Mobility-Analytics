"""
data_ingest.py - Raw layer loader (CSV -> DuckDB)
--*
ingest.py - Raw Data Ingestion Pipeline

This script automates the ingestion of the mobility-on-demand CSV datasets into a DuckDB database.
It automatically discovers source files, loads them into the raw schema without modifying original values (all columns as text).
The pipeline supports multiple CSV files per table and safe re-ingestion of updated source files.

Folder convention (no code change needed to add a table):
    data/raw/users.csv              -> raw.users
    data/raw/drivers.csv            -> raw.drivers
    data/raw/bookings/*.csv         -> raw.bookings   (many files, one table)

"""

import argparse
import logging
from pathlib import Path
import duckdb

logging.basicConfig(level=logging.INFO, format="%(asctime)s | %(levelname)s | %(message)s")
log = logging.getLogger("ingest")


def clean_name(name: str) -> str:
    return name.lower().replace("-", "_").replace(" ", "_")


def discover(raw_dir: Path) -> dict[str, list[Path]]:
    """Return {table_name: [csv files]} by looking at what is in raw_dir."""
    sources = {}
    for item in sorted(raw_dir.iterdir()):
        if item.is_file() and item.suffix.lower() == ".csv":
            sources[clean_name(item.stem)] = [item]           # one file = one table
        elif item.is_dir():
            files = sorted(item.glob("*.csv"))
            if files:
                sources[clean_name(item.name)] = files        # folder = one table
    return sources


def load_file(con, table: str, file: Path) -> int:
    """Load one CSV into raw.<table>. Re-running replaces that file's rows."""
    path = file.as_posix().replace("'", "''")
    source = f"read_csv('{path}', header=true, all_varchar=true)"

    # Create the table the first time (columns of the CSV + 2 tracking columns)
    con.execute(
        f"""
        create table if not exists raw.{table} as
        select *, cast(null as varchar) as _source_file, current_timestamp as _ingested_at
        from {source} limit 0
        """
    )

    con.execute("begin")
    try:
        con.execute(f"delete from raw.{table} where _source_file = ?", [file.name])
        con.execute(
            f"""
            insert into raw.{table} by name
            select *, ? as _source_file, current_timestamp as _ingested_at
            from {source}
            """,
            [file.name],
        )
        con.execute("commit")
    except Exception:
        con.execute("rollback")
        raise

    return con.execute(
        f"select count(*) from raw.{table} where _source_file = ?", [file.name]
    ).fetchone()[0]


def main() -> None:
    parser = argparse.ArgumentParser(description="Ingest raw CSVs into DuckDB")
    parser.add_argument("--raw-dir", default="data/raw", type=Path)
    parser.add_argument("--db", default="data/warehouse.duckdb", type=Path)
    args = parser.parse_args()

    sources = discover(args.raw_dir)
    if not sources:
        raise SystemExit(f"No CSV found in {args.raw_dir}")
    log.info("Found %d tables: %s", len(sources), ", ".join(sources))

    args.db.parent.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(args.db))
    con.execute("create schema if not exists raw")

    failures = 0
    for table, files in sources.items():
        for file in files:
            try:
                n = load_file(con, table, file)
                (log.warning if n == 0 else log.info)("raw.%-12s <- %-26s %6d rows", table, file.name, n)
            except Exception as exc:
                log.error("Failed on %s: %s", file.name, exc)
                failures += 1

    log.info("---- Summary ----")
    for table in sources:
        total = con.execute(f"select count(*) from raw.{table}").fetchone()[0]
        log.info("raw.%-12s total %7d rows", table, total)

    con.close()
    if failures:
        raise SystemExit(f"Ingestion finished with {failures} failure(s)")


if __name__ == "__main__":
    main()