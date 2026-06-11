import os


class Config:
    """Configuration loaded from environment variables."""

    # PostgreSQL Data Warehouse
    DW_HOST = os.getenv("DW_HOST", "localhost")
    DW_PORT = int(os.getenv("DW_PORT", "5432"))
    DW_NAME = os.getenv("DW_NAME", "university_dw")
    DW_USER = os.getenv("DW_USER", "dw_admin")
    DW_PASSWORD = os.getenv("DW_PASSWORD", "dw_secret_2024")

    # Data Lake API
    DATALAKE_API_URL = os.getenv("DATALAKE_API_URL", "http://127.0.0.1:8001")
    DATALAKE_USER = os.getenv("DATALAKE_USER", "admin")
    DATALAKE_PASSWORD = os.getenv("DATALAKE_PASSWORD", "admin")

    # ETL Schedule (cron-style for the scheduler)
    ETL_SCHEDULE = os.getenv("ETL_SCHEDULE", "0 */6 * * *")

    @classmethod
    def dsn(cls) -> str:
        return (
            f"host={cls.DW_HOST} port={cls.DW_PORT} "
            f"dbname={cls.DW_NAME} user={cls.DW_USER} password={cls.DW_PASSWORD}"
        )
