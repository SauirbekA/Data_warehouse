import psycopg2
from psycopg2.extras import execute_values
import logging

from config import Config

logger = logging.getLogger(__name__)


def get_connection():
    """Create a new database connection."""
    return psycopg2.connect(Config.dsn())


def insert_batch(table: str, columns: list[str], rows: list[tuple]):
    """Insert a batch of rows into a table using execute_values for performance."""
    if not rows:
        logger.info(f"No rows to insert into {table}")
        return 0

    cols = ", ".join(columns)
    query = f"INSERT INTO {table} ({cols}) VALUES %s ON CONFLICT DO NOTHING"

    conn = get_connection()
    try:
        with conn.cursor() as cur:
            execute_values(cur, query, rows)
            inserted = cur.rowcount
        conn.commit()
        logger.info(f"Inserted {inserted} rows into {table}")
        return inserted
    except Exception as e:
        conn.rollback()
        logger.error(f"Error inserting into {table}: {e}")
        raise
    finally:
        conn.close()


def execute_query(query: str, params: tuple = None) -> list:
    """Execute a SELECT query and return results."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(query, params)
            return cur.fetchall()
    finally:
        conn.close()


def execute_statement(query: str, params: tuple = None):
    """Execute an INSERT/UPDATE/DELETE statement."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(query, params)
            affected = cur.rowcount
        conn.commit()
        return affected
    finally:
        conn.close()
