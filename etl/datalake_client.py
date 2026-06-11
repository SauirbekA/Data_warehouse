"""
Data Lake API Client
====================
Connects to the Data Lake API at http://127.0.0.1:8001

The Data Lake uses a medallion architecture (Bronze → Silver → Gold)
with JWT Bearer authentication.

Endpoints:
  - /api/v1/auth/login           → get JWT token
  - /api/v1/bronze               → raw ingested data
  - /api/v1/silver               → cleaned/transformed data
  - /api/v1/gold/summaries       → aggregated summaries
  - /api/v1/gold/stats           → overall lake statistics
  - /api/v1/gold/university-dashboard → university-wide KPIs
  - /api/v1/gold/department/{dept}    → per-department analytics
  - /api/v1/sync/pg/tables       → list DW tables
  - /api/v1/sync/pull/table      → pull DW table into lake
  - /api/v1/sync/push/gold       → push gold data to DW
  - /api/v1/sync/push/all        → push all tiers to DW
"""

import httpx
import logging
from typing import Any

from config import Config

logger = logging.getLogger(__name__)

TIMEOUT = 30.0


class DataLakeClient:
    """HTTP client for the Data Lake REST API with JWT auth."""

    def __init__(self, base_url: str = None):
        self.base_url = (base_url or Config.DATALAKE_API_URL).rstrip("/")
        self._token: str | None = None
        self._client: httpx.Client | None = None

    @property
    def client(self) -> httpx.Client:
        if self._client is None:
            headers = {}
            if self._token:
                headers["Authorization"] = f"Bearer {self._token}"
            self._client = httpx.Client(
                base_url=self.base_url, timeout=TIMEOUT, headers=headers
            )
        return self._client

    # ── Authentication ───────────────────────────────────────

    def login(self, username: str = None, password: str = None) -> bool:
        """Authenticate with the Data Lake API and store JWT token."""
        username = username or Config.DATALAKE_USER
        password = password or Config.DATALAKE_PASSWORD
        try:
            resp = httpx.post(
                f"{self.base_url}/api/v1/auth/login",
                json={"username": username, "password": password},
                timeout=TIMEOUT,
            )
            resp.raise_for_status()
            data = resp.json()
            self._token = data["access_token"]
            # Recreate client with new auth header
            if self._client:
                self._client.close()
                self._client = None
            logger.info(
                "Authenticated as '%s' (role: %s, expires: %d min)",
                data.get("username"),
                data.get("role"),
                data.get("expires_in_minutes", 0),
            )
            return True
        except httpx.HTTPStatusError as e:
            logger.error("Login failed (HTTP %d): %s", e.response.status_code, e)
            return False
        except Exception as e:
            logger.error("Login failed: %s", e)
            return False

    # ── Health ───────────────────────────────────────────────

    def health_check(self) -> bool:
        """Check if the Data Lake API is reachable."""
        try:
            resp = httpx.get(f"{self.base_url}/api/health", timeout=5)
            return resp.status_code == 200
        except httpx.ConnectError:
            logger.warning("Data Lake API not reachable at %s", self.base_url)
            return False

    # ── Generic requests ─────────────────────────────────────

    def get(self, endpoint: str, params: dict = None) -> Any:
        try:
            resp = self.client.get(endpoint, params=params)
            resp.raise_for_status()
            return resp.json()
        except httpx.HTTPStatusError as e:
            logger.error("HTTP %d on GET %s: %s", e.response.status_code, endpoint, e)
            raise

    def post(self, endpoint: str, data: dict = None, params: dict = None) -> Any:
        try:
            resp = self.client.post(endpoint, json=data, params=params)
            resp.raise_for_status()
            return resp.json()
        except httpx.HTTPStatusError as e:
            logger.error("HTTP %d on POST %s: %s", e.response.status_code, endpoint, e)
            raise

    # ── Discovery ────────────────────────────────────────────

    def get_openapi_spec(self) -> dict:
        resp = httpx.get(f"{self.base_url}/openapi.json", timeout=TIMEOUT)
        resp.raise_for_status()
        return resp.json()

    def list_endpoints(self) -> list[str]:
        spec = self.get_openapi_spec()
        return list(spec.get("paths", {}).keys())

    # ── Bronze tier (raw data) ───────────────────────────────

    def list_bronze(self, skip: int = 0, limit: int = 100, **filters) -> Any:
        """List bronze-tier items. Filters: file_type, category, department, academic_year."""
        params = {"skip": skip, "limit": limit, **{k: v for k, v in filters.items() if v}}
        return self.get("/api/v1/bronze", params=params)

    def get_bronze_item(self, item_id: str) -> Any:
        return self.get(f"/api/v1/bronze/{item_id}")

    # ── Silver tier (cleaned data) ───────────────────────────

    def list_silver(self, skip: int = 0, limit: int = 100, **filters) -> Any:
        """List silver-tier items. Filters: status, category."""
        params = {"skip": skip, "limit": limit, **{k: v for k, v in filters.items() if v}}
        return self.get("/api/v1/silver", params=params)

    def get_silver_item(self, item_id: str) -> Any:
        return self.get(f"/api/v1/silver/{item_id}")

    # ── Gold tier (aggregated analytics) ─────────────────────

    def get_gold_summaries(self, skip: int = 0, limit: int = 100, **filters) -> Any:
        """List gold summaries. Filters: source_type, category, department."""
        params = {"skip": skip, "limit": limit, **{k: v for k, v in filters.items() if v}}
        return self.get("/api/v1/gold/summaries", params=params)

    def get_stats(self) -> Any:
        """Overall data lake statistics."""
        return self.get("/api/v1/gold/stats")

    def get_university_dashboard(self) -> Any:
        """University-wide aggregated dashboard."""
        return self.get("/api/v1/gold/university-dashboard")

    def get_department_analytics(self, department: str) -> Any:
        """Per-department analytics."""
        return self.get(f"/api/v1/gold/department/{department}")

    # ── Sync (bi-directional DW ↔ Lake) ──────────────────────

    def sync_health(self) -> Any:
        return self.get("/api/v1/sync/health")

    def list_pg_tables(self) -> Any:
        """List tables in the PostgreSQL data warehouse (from the lake's perspective)."""
        return self.get("/api/v1/sync/pg/tables")

    def preview_pg_table(self, table_name: str, limit: int = 10) -> Any:
        """Preview rows from a PG table without ingesting."""
        return self.get(f"/api/v1/sync/pg/table/{table_name}/preview", params={"limit": limit})

    def pull_table_to_lake(self, table_name: str, category: str = "general",
                           department: str = None, academic_year: str = None,
                           semester: str = None) -> Any:
        """Pull a DW table into the data lake (Bronze → Silver → Gold pipeline)."""
        params = {"table_name": table_name, "category": category}
        if department:
            params["department"] = department
        if academic_year:
            params["academic_year"] = academic_year
        if semester:
            params["semester"] = semester
        return self.post("/api/v1/sync/pull/table", params=params)

    def push_gold_to_dw(self) -> Any:
        """Push gold-tier data from lake to DW."""
        return self.post("/api/v1/sync/push/gold")

    def push_all_to_dw(self) -> Any:
        """Push all tier data from lake to DW."""
        return self.post("/api/v1/sync/push/all")

    # ── Pipeline ─────────────────────────────────────────────

    def get_pipeline_status(self, bronze_id: str) -> Any:
        return self.get(f"/api/v1/pipeline/{bronze_id}")

    # ── Ingest ───────────────────────────────────────────────

    def ingest_json(self, data: dict) -> Any:
        """Ingest JSON data into the lake."""
        return self.post("/api/v1/ingest/json", data=data)

    # ── Lifecycle ────────────────────────────────────────────

    def close(self):
        if self._client:
            self._client.close()

    def __enter__(self):
        return self

    def __exit__(self, *args):
        self.close()
