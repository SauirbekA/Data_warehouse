"""
University Data Warehouse - ETL Service
========================================
Runs the ETL pipeline on a schedule, pulling data from the
Data Lake API (http://127.0.0.1:8001) into the PostgreSQL warehouse.

The service:
  1. Runs an initial ETL on startup
  2. Schedules recurring ETL based on ETL_SCHEDULE env var
  3. Gracefully handles the Data Lake being unavailable
"""

import logging
import signal
import sys
import time

import schedule

from config import Config
from etl_pipeline import run_full_pipeline

# ── Logging setup ────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger("etl-main")

# ── Graceful shutdown ────────────────────────────────────────
running = True


def shutdown(signum, frame):
    global running
    logger.info("Received signal %s, shutting down...", signum)
    running = False


signal.signal(signal.SIGINT, shutdown)
signal.signal(signal.SIGTERM, shutdown)


# ── Schedule parsing ─────────────────────────────────────────
def setup_schedule():
    """
    Parse ETL_SCHEDULE and configure the scheduler.
    Supports simple formats: 'HH:MM', or interval like '*/6' (every 6 hours).
    """
    sched = Config.ETL_SCHEDULE

    # Parse cron-like format "0 */N * * *" → every N hours
    if "*/" in sched:
        parts = sched.split()
        if len(parts) >= 2 and "*/" in parts[1]:
            hours = int(parts[1].replace("*/", ""))
            schedule.every(hours).hours.do(run_full_pipeline)
            logger.info("Scheduled ETL every %d hours", hours)
            return

    # Default: every 6 hours
    schedule.every(6).hours.do(run_full_pipeline)
    logger.info("Scheduled ETL every 6 hours (default)")


# ── Main ─────────────────────────────────────────────────────
def main():
    logger.info("=" * 60)
    logger.info("University Data Warehouse - ETL Service")
    logger.info("Data Lake API: %s", Config.DATALAKE_API_URL)
    logger.info("DW Database:   %s@%s:%s/%s", Config.DW_USER, Config.DW_HOST, Config.DW_PORT, Config.DW_NAME)
    logger.info("Schedule:      %s", Config.ETL_SCHEDULE)
    logger.info("=" * 60)

    # Run initial ETL
    logger.info("Running initial ETL pipeline...")
    run_full_pipeline()

    # Setup recurring schedule
    setup_schedule()

    # Keep running
    logger.info("ETL service running. Waiting for next scheduled run...")
    while running:
        schedule.run_pending()
        time.sleep(60)

    logger.info("ETL service stopped.")


if __name__ == "__main__":
    main()
