from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    PROJECT_NAME: str = "fastapp"
    APP_HOST: str = "127.0.0.1"
    APP_PORT: int = 8000

    DB_HOST: str = "localhost"
    DB_NAME: str = "fastdb"
    DB_PASSWORD: str = ""
    DATABASE_URL: str = "sqlite+aiosqlite:///./fastdb.db"

    SECRET_KEY: str = "fallback-dev-secret"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60

    GEMINI_API_KEY: str = ""
    GOOGLE_CLIENT_ID: str = ""
    GOOGLE_CLIENT_SECRET: str = ""

    BASE_DIR: Path = Path(__file__).resolve().parent.parent.parent
    INTERNAL_STORAGE: Path = BASE_DIR / "InternalStorage"
    APP_MEDIA_STORAGE: Path = Path("D:/Documents/AppMediaStorage")

    def init_directories(self) -> None:
        self.INTERNAL_STORAGE.mkdir(parents=True, exist_ok=True)
        (self.INTERNAL_STORAGE / "temp_uploads").mkdir(exist_ok=True)
        self.APP_MEDIA_STORAGE.mkdir(parents=True, exist_ok=True)

settings = Settings()
settings.init_directories()