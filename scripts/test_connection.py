"""
Quick test script to verify both the Data Warehouse and Data Lake connections.
Run this after 'docker compose up' to verify everything works.

Usage:
    python scripts/test_connection.py
"""

import psycopg2
import httpx
import sys


DW_DSN = "host=localhost port=5432 dbname=university_dw user=dw_admin password=dw_secret_2024"
DATALAKE_URL = "http://127.0.0.1:8001"


def test_warehouse():
    print("=" * 50)
    print("Testing PostgreSQL Data Warehouse...")
    print("=" * 50)

    try:
        conn = psycopg2.connect(DW_DSN)
        cur = conn.cursor()

        # Test tables
        cur.execute("""
            SELECT table_name FROM information_schema.tables
            WHERE table_schema = 'public'
            ORDER BY table_name;
        """)
        tables = [r[0] for r in cur.fetchall()]
        print(f"\nTables found ({len(tables)}):")
        for t in tables:
            cur.execute(f"SELECT COUNT(*) FROM {t}")
            count = cur.fetchone()[0]
            print(f"  {t:40s} -> {count:>6d} rows")

        # Test a view
        cur.execute("SELECT COUNT(*) FROM vw_university_kpis")
        kpi_count = cur.fetchone()[0]
        print(f"\nvw_university_kpis entries: {kpi_count}")

        cur.close()
        conn.close()
        print("\n[OK] Data Warehouse connection successful!")
        return True

    except Exception as e:
        print(f"\n[FAIL] Data Warehouse connection failed: {e}")
        return False


def test_datalake():
    print("\n" + "=" * 50)
    print("Testing Data Lake API...")
    print("=" * 50)

    try:
        resp = httpx.get(f"{DATALAKE_URL}/docs", timeout=5)
        print(f"\n  /docs -> HTTP {resp.status_code}")

        resp = httpx.get(f"{DATALAKE_URL}/openapi.json", timeout=5)
        if resp.status_code == 200:
            spec = resp.json()
            paths = list(spec.get("paths", {}).keys())
            print(f"\n  Endpoints discovered ({len(paths)}):")
            for p in paths:
                print(f"    {p}")

        print("\n[OK] Data Lake API connection successful!")
        return True

    except httpx.ConnectError:
        print(f"\n[WARN] Data Lake API not reachable at {DATALAKE_URL}")
        print("       Start the Data Lake service and try again.")
        return False
    except Exception as e:
        print(f"\n[FAIL] Data Lake API test failed: {e}")
        return False


if __name__ == "__main__":
    dw_ok = test_warehouse()
    dl_ok = test_datalake()

    print("\n" + "=" * 50)
    print("Summary")
    print("=" * 50)
    print(f"  Data Warehouse: {'OK' if dw_ok else 'FAIL'}")
    print(f"  Data Lake API:  {'OK' if dl_ok else 'NOT AVAILABLE'}")

    if not dw_ok:
        sys.exit(1)
