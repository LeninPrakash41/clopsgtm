from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from sqlalchemy.orm import DeclarativeBase, sessionmaker


class Settings(BaseSettings):
    database_url: str = "postgresql+psycopg://clops:clops@localhost:5432/clops_gtm"
    db_host: str | None = None
    db_user: str = "clops"
    db_password: str | None = None
    db_name: str = "clops_gtm"
    db_port: int = 5432
    openai_api_key: str | None = None
    openai_model: str = "gpt-6.2-astra"
    app_secret: str = "dev-only-change-this-secret-before-production"
    superadmin_email: str | None = None
    superadmin_password: str | None = None
    encryption_key: str | None = None
    cors_origins: str = "http://localhost:3000,http://localhost:3001,http://localhost:3002"
    razorpay_key_id: str | None = None
    razorpay_key_secret: str | None = None
    bank_transfer_instructions: str = "Contact billing@clopsai.com for bank transfer instructions."
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
database = URL.create(
    "postgresql+psycopg",
    username=settings.db_user,
    password=settings.db_password,
    host=settings.db_host,
    port=settings.db_port,
    database=settings.db_name,
) if settings.db_host and settings.db_password else settings.database_url
engine = create_engine(database, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)


class Base(DeclarativeBase):
    pass


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
