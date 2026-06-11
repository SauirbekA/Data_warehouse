"""
ETL Pipeline
=============
Bi-directional data sync between the Data Lake API and the PostgreSQL
data warehouse.

Pull: Gold summaries & analytics from Data Lake → staging tables in DW
Push: DW dimension/fact tables → Data Lake (Bronze → Silver → Gold)
"""

import json
import logging
from datetime import datetime

from datalake_client import DataLakeClient
from db import insert_batch, execute_query, execute_statement

logger = logging.getLogger(__name__)


# ── Helpers ──────────────────────────────────────────────────

def safe_str(val, default="") -> str:
    return str(val).strip() if val else default


def safe_float(val, default=0.0) -> float:
    try:
        return float(val)
    except (TypeError, ValueError):
        return default


# ── Staging table for lake data ──────────────────────────────

STAGING_DDL = """
CREATE TABLE IF NOT EXISTS stg_datalake_gold (
    id              SERIAL PRIMARY KEY,
    source_endpoint VARCHAR(200) NOT NULL,
    fetched_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data            JSONB NOT NULL
);
"""


def ensure_staging_table():
    """Create the staging table if it doesn't exist."""
    execute_statement(STAGING_DDL)
    logger.info("Staging table stg_datalake_gold ready")


# ── PULL: Data Lake → Warehouse ──────────────────────────────

def pull_gold_summaries(client: DataLakeClient):
    """Pull gold-tier summaries from the lake into staging."""
    logger.info("PULL: Gold summaries")
    try:
        data = client.get_gold_summaries(limit=100)
        if not data:
            logger.info("PULL: No gold summaries returned")
            return
        items = data if isinstance(data, list) else [data]
        rows = [("/api/v1/gold/summaries", datetime.now(), json.dumps(item)) for item in items]
        insert_batch("stg_datalake_gold", ["source_endpoint", "fetched_at", "data"], rows)
        logger.info("PULL: Stored %d gold summaries", len(rows))
    except Exception as e:
        logger.error("PULL gold summaries failed: %s", e)


def pull_university_dashboard(client: DataLakeClient):
    """Pull university dashboard data."""
    logger.info("PULL: University dashboard")
    try:
        data = client.get_university_dashboard()
        if data:
            execute_statement(
                "INSERT INTO stg_datalake_gold (source_endpoint, fetched_at, data) VALUES (%s, %s, %s)",
                ("/api/v1/gold/university-dashboard", datetime.now(), json.dumps(data)),
            )
            logger.info("PULL: University dashboard stored")
    except Exception as e:
        logger.error("PULL university dashboard failed: %s", e)


def pull_lake_stats(client: DataLakeClient):
    """Pull overall data lake statistics."""
    logger.info("PULL: Lake stats")
    try:
        data = client.get_stats()
        if data:
            execute_statement(
                "INSERT INTO stg_datalake_gold (source_endpoint, fetched_at, data) VALUES (%s, %s, %s)",
                ("/api/v1/gold/stats", datetime.now(), json.dumps(data)),
            )
            logger.info("PULL: Lake stats stored")
    except Exception as e:
        logger.error("PULL lake stats failed: %s", e)


def pull_department_analytics(client: DataLakeClient):
    """Pull analytics for each department in the warehouse."""
    logger.info("PULL: Department analytics")
    try:
        depts = execute_query("SELECT department_code FROM dim_department")
        for (dept_code,) in depts:
            try:
                data = client.get_department_analytics(dept_code)
                if data:
                    execute_statement(
                        "INSERT INTO stg_datalake_gold (source_endpoint, fetched_at, data) VALUES (%s, %s, %s)",
                        (f"/api/v1/gold/department/{dept_code}", datetime.now(), json.dumps(data)),
                    )
                    logger.info("PULL: Department %s analytics stored", dept_code)
            except Exception as e:
                logger.warning("PULL department %s failed: %s", dept_code, e)
    except Exception as e:
        logger.error("PULL department analytics failed: %s", e)


def pull_silver_data(client: DataLakeClient):
    """Pull silver-tier cleaned data from the lake."""
    logger.info("PULL: Silver data")
    try:
        data = client.list_silver(limit=100)
        if not data:
            logger.info("PULL: No silver data returned")
            return
        items = data if isinstance(data, list) else [data]
        rows = [("/api/v1/silver", datetime.now(), json.dumps(item)) for item in items]
        insert_batch("stg_datalake_gold", ["source_endpoint", "fetched_at", "data"], rows)
        logger.info("PULL: Stored %d silver records", len(rows))
    except Exception as e:
        logger.error("PULL silver data failed: %s", e)


# ── PUSH: Warehouse → Data Lake ──────────────────────────────

def push_tables_to_lake(client: DataLakeClient):
    """Push key DW tables to the Data Lake for processing."""
    logger.info("PUSH: DW tables → Data Lake")
    tables = [
        ("dim_student", "students"),
        ("dim_professor", "faculty"),
        ("dim_course", "courses"),
        ("dim_department", "departments"),
        ("fact_enrollment", "enrollment"),
        ("fact_academic_performance", "academic"),
        ("fact_financial", "financial"),
        ("fact_research", "research"),
    ]
    for table_name, category in tables:
        try:
            result = client.pull_table_to_lake(
                table_name=table_name,
                category=category,
                academic_year="2025-2026",
            )
            logger.info("PUSH: %s → lake: %s", table_name, result)
        except Exception as e:
            logger.warning("PUSH %s failed: %s", table_name, e)


def push_gold_from_lake(client: DataLakeClient):
    """Trigger the lake to push its gold data to the DW."""
    logger.info("PUSH: Trigger lake → DW gold sync")
    try:
        result = client.push_gold_to_dw()
        logger.info("PUSH gold result: %s", result)
    except Exception as e:
        logger.error("PUSH gold failed: %s", e)


# ── Main pipeline orchestrator ───────────────────────────────

def run_full_pipeline():
    """Run the complete bi-directional ETL pipeline."""
    start = datetime.now()
    logger.info("=" * 60)
    logger.info("ETL Pipeline started at %s", start.isoformat())
    logger.info("=" * 60)

    with DataLakeClient() as client:
        # Check if Data Lake is available
        if not client.health_check():
            logger.warning(
                "Data Lake API not available at %s. "
                "Skipping ETL. The warehouse works with its seed data.",
                client.base_url,
            )
            return

        # Authenticate
        if not client.login():
            logger.error("Authentication failed. Skipping ETL.")
            return

        # Ensure staging tables exist
        ensure_staging_table()

        # Discover endpoints
        endpoints = client.list_endpoints()
        logger.info("Available endpoints (%d): %s", len(endpoints), endpoints)

        # ── Phase 1: PULL — Lake → Warehouse ──
        logger.info("── Phase 1: PULL (Lake → Warehouse) ──")
        pull_lake_stats(client)
        pull_university_dashboard(client)
        pull_gold_summaries(client)
        pull_department_analytics(client)
        pull_silver_data(client)

        # ── Phase 2: PUSH — Warehouse → Lake ──
        logger.info("── Phase 2: PUSH (Warehouse → Lake) ──")
        push_tables_to_lake(client)

        # ── Phase 3: Sync back gold after lake processes ──
        logger.info("── Phase 3: Trigger lake gold → DW sync ──")
        push_gold_from_lake(client)

    elapsed = (datetime.now() - start).total_seconds()
    logger.info("=" * 60)
    logger.info("ETL Pipeline completed in %.2f seconds", elapsed)
    logger.info("=" * 60)
