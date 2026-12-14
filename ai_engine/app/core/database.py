from sqlalchemy import text
from sqlmodel import SQLModel, Session, create_engine

from app.core.config import settings

# SQLite requires check_same_thread=False for multi-threaded use in FastAPI.
_is_sqlite = settings.database_url.startswith("sqlite")
_connect_args = {"check_same_thread": False} if _is_sqlite else {}
_execution_options = (
    {} if _is_sqlite else {"schema_translate_map": {None: settings.db_schema}}
)

engine = create_engine(
    settings.database_url,
    connect_args=_connect_args,
    execution_options=_execution_options,
    echo=settings.app_env == "development",
)


def create_db_and_tables() -> None:
    """Create AI-owned tables inside the isolated `ai_engine` PostgreSQL schema."""
    if not _is_sqlite:
        schema_name = settings.db_schema.replace('"', "")
        with engine.begin() as conn:
            conn.execute(text(f'CREATE SCHEMA IF NOT EXISTS "{schema_name}"'))
    SQLModel.metadata.create_all(engine)


def get_session():
    """FastAPI dependency that yields a database session."""
    with Session(engine) as session:
        yield session
