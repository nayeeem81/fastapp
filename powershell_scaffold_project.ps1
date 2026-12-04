<#
.SYNOPSIS
    Consolidated Industry-Standard FastAPI + ML + Jinja2 + Bootstrap 5 + jQuery + OAuth + Alembic Project Scaffolder & GitHub Initializer
.DESCRIPTION
    Creates the complete directory structure, generates all backend/frontend/test files (UTF-8 without BOM),
    downloads Bootstrap 5 & jQuery locally into frontend/static/vendor, creates pyproject.toml with optional [ml] extras,
    routes pip cache/temp to D: drive to keep C: clean,
    configures Async Alembic migrations (alembic.ini + alembic/env.py) for SQLite & PostgreSQL,
    prompts for Database settings, App Host/Port, Gemini API key, and GitHub CLI auto-creation,
    includes out-of-the-box HttpOnly cookie & JWT blacklist route protection on /home,
    initializes a local Python virtual environment, runs Pytest, pushes cleanly to GitHub,
    and optionally launches the FastAPI server and default web browser.
#>

$ErrorActionPreference = "Stop"

# Helper function: Write UTF-8 WITHOUT BOM (Prevents Python tomllib BOM crash on Windows PowerShell 5.1)
function Write-Utf8NoBom {
    param (
        [string]$Path,
        [string]$Content
    )
    $Utf8NoBomEncoding = New-Object System.Text.UTF8Encoding($false)
    $NormalizedContent = $Content -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText((Join-Path (Get-Location) $Path), $NormalizedContent, $Utf8NoBomEncoding)
}

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "   FastAPI Full-Stack AI Platform Scaffolder" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

# --- 1. Gather User Inputs Securely ---
$ProjectName = Read-Host "Enter Project Name (default: fastapi-ai-platform)"
if ([string]::IsNullOrWhiteSpace($ProjectName)) { $ProjectName = "fastapi-ai-platform" }

# Database Configuration Prompts
Write-Host "`n--- Database Configuration ---" -ForegroundColor Cyan
$DbEngineChoice = Read-Host "Database Engine: [1] SQLite (zero setup) or [2] PostgreSQL"
if ($DbEngineChoice -eq "2") {
    $DbHost = Read-Host "Database Host (default: localhost)"
    if ([string]::IsNullOrWhiteSpace($DbHost)) { $DbHost = "localhost" }

    $DbPort = Read-Host "Database Port (default: 5432)"
    if ([string]::IsNullOrWhiteSpace($DbPort)) { $DbPort = "5432" }

    $DbName = Read-Host "Database Name (default: default_template_db)"
    if ([string]::IsNullOrWhiteSpace($DbName)) { $DbName = "default_template_db" }

    $DbUser = Read-Host "Database User (default: postgres)"
    if ([string]::IsNullOrWhiteSpace($DbUser)) { $DbUser = "postgres" }

    $DbPassSecure = Read-Host "Database Password (hidden input)" -AsSecureString
    $DbBSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($DbPassSecure)
    $DbPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($DbBSTR)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($DbBSTR)

    $DatabaseUrl = "postgresql+asyncpg://${DbUser}:${DbPassword}@${DbHost}:${DbPort}/${DbName}"
} else {
    $DbHost = Read-Host "Database Host (default: localhost)"
    if ([string]::IsNullOrWhiteSpace($DbHost)) { $DbHost = "localhost" }

    $DbName = Read-Host "Database Name (default: default_template_db)"
    if ([string]::IsNullOrWhiteSpace($DbName)) { $DbName = "default_template_db" }

    $DbPassSecure = Read-Host "Database Password (optional for SQLite, hidden input)" -AsSecureString
    $DbBSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($DbPassSecure)
    $DbPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($DbBSTR)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($DbBSTR)

    $DatabaseUrl = "sqlite+aiosqlite:///./${DbName}.db"
}

# Application Host & Port Prompts
Write-Host "`n--- Web Server Configuration ---" -ForegroundColor Cyan
$AppHost = Read-Host "App Host (default: 127.0.0.1)"
if ([string]::IsNullOrWhiteSpace($AppHost)) { $AppHost = "127.0.0.1" }

$AppPort = Read-Host "App Port (default: 8000)"
if ([string]::IsNullOrWhiteSpace($AppPort)) { $AppPort = "8000" }

# Gemini API Key Prompt
Write-Host "`n--- AI API Configuration ---" -ForegroundColor Cyan
$GeminiKeySecure = Read-Host "Enter your GEMINI_API_KEY (hidden input, stored ONLY in .env)" -AsSecureString
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($GeminiKeySecure)
$GeminiApiKey = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)

# Optional Heavy ML Packages Prompt
Write-Host "`n--- Python Dependency Scope ---" -ForegroundColor Cyan
$InstallMlChoice = Read-Host "Install heavy local PyTorch/TorchAudio/Transformers (~4GB)? (Y/N, default: N - keeps C: drive fast & light)"

# Check if GitHub CLI (gh) is installed and authenticated
$GhInstalled = $null -ne (Get-Command "gh" -ErrorAction SilentlyContinue)
$AutoCreateRepo = $false
$RepoVisibility = "private"
$GitHubRepoUrl = ""

Write-Host "`n--- GitHub Repository Configuration ---" -ForegroundColor Cyan
if ($GhInstalled) {
    Write-Host "[GitHub CLI (gh) Detected]" -ForegroundColor Green
    $CreateChoice = Read-Host "Auto-create a new GitHub repository '$ProjectName' via gh CLI? (Y/N, default: N)"
    if ($CreateChoice -match "^[Yy]$") {
        $AutoCreateRepo = $true
        $VisChoice = Read-Host "Repository visibility: [1] Private (default) or [2] Public"
        if ($VisChoice -eq "2") { $RepoVisibility = "public" }
    }
}

if (-not $AutoCreateRepo) {
    $GitHubRepoUrl = Read-Host "Enter an existing empty GitHub Repo URL (e.g., https://github.com/username/repo.git) or press Enter to skip"
}

# --- 2. Create Directory Structure ---
Write-Host "`n[1/8] Creating folder structure..." -ForegroundColor Yellow

$Directories = @(
    "InternalStorage\temp_uploads",
    "InternalStorage\cache",
    "alembic\versions",
    "app\core",
    "app\db",
    "app\models",
    "app\schemas",
    "app\api\web",
    "app\api\v1",
    "app\services",
    "app\utils\ml_models",
    "frontend\static\css",
    "frontend\static\js",
    "frontend\static\img",
    "frontend\static\vendor\bootstrap\css",
    "frontend\static\vendor\bootstrap\js",
    "frontend\static\vendor\jquery",
    "frontend\templates",
    "tests"
)

foreach ($dir in $Directories) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

# Create External Media Storage & Pip Cache on D: Drive
$ExternalMediaPath = "D:\Documents\AppMediaStorage"
New-Item -ItemType Directory -Force -Path $ExternalMediaPath | Out-Null
New-Item -ItemType Directory -Force -Path "D:\PipCache" | Out-Null
$env:PIP_CACHE_DIR = "D:\PipCache"

# Create __init__.py files for all Python packages
$PythonPackages = @(
    "app", "app\core", "app\db", "app\models", "app\schemas",
    "app\api", "app\api\web", "app\api\v1", "app\services",
    "app\utils", "app\utils\ml_models", "tests"
)
foreach ($pkg in $PythonPackages) {
    Write-Utf8NoBom -Path "$pkg\__init__.py" -Content ""
}

# --- 3. Download Bootstrap 5 & jQuery Locally ---
Write-Host "[2/8] Downloading Bootstrap 5 & jQuery locally into frontend/static/vendor..." -ForegroundColor Yellow

Invoke-WebRequest -Uri "https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" `
    -OutFile "frontend\static\vendor\bootstrap\css\bootstrap.min.css"

Invoke-WebRequest -Uri "https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js" `
    -OutFile "frontend\static\vendor\bootstrap\js\bootstrap.bundle.min.js"

Invoke-WebRequest -Uri "https://code.jquery.com/jquery-3.7.1.min.js" `
    -OutFile "frontend\static\vendor\jquery\jquery-3.7.1.min.js"

# --- 4. Create Security, Config & Alembic Files ---
Write-Host "[3/8] Generating .gitignore, .dockerignore, .env, pyproject.toml, and Async Alembic setup..." -ForegroundColor Yellow

Write-Utf8NoBom -Path ".gitignore" -Content @'
# Secrets & Environment Variables (CRITICAL: Never push to GitHub)
.env
.env.*
*.pem
*.key
secrets.json

# Python Virtual Environments & Cache
.venv/
venv/
env/
__pycache__/
*.py[cod]
*$py.class
.pytest_cache/
.ruff_cache/
*.egg-info/
build/
dist/

# Local SQLite Databases
*.db
*.sqlite
*.sqlite3

# Internal Storage & Heavy ML Weights
InternalStorage/
*.pt
*.pth
*.onnx
*.safetensors
*.bin
*.wav
*.mp4

# IDEs & OS Files
.vscode/
.idea/
.DS_Store
Thumbs.db
'@

Write-Utf8NoBom -Path ".dockerignore" -Content @'
.git
.gitignore
.venv
venv
.env
__pycache__
*.pyc
tests
InternalStorage
*.db
.pytest_cache
'@

# Generate Random JWT Secret
$JwtSecret = -join ((65..90) + (97..122) + (48..57) | Get-Random -Count 48 | ForEach-Object {[char]$_})

# .env (Excluded from Git)
Write-Utf8NoBom -Path ".env" -Content @"
PROJECT_NAME="$ProjectName"
APP_HOST="$AppHost"
APP_PORT=$AppPort

# Database Settings
DB_HOST="$DbHost"
DB_NAME="$DbName"
DB_PASSWORD="$DbPassword"
DATABASE_URL="$DatabaseUrl"

# Security
SECRET_KEY="$JwtSecret"
ALGORITHM="HS256"
ACCESS_TOKEN_EXPIRE_MINUTES=60

# AI & OAuth Secrets (Local Only - Ignored by Git)
GEMINI_API_KEY="$GeminiApiKey"
GOOGLE_CLIENT_ID=""
GOOGLE_CLIENT_SECRET=""

# Storage Paths
APP_MEDIA_STORAGE="D:/Documents/AppMediaStorage"
"@

# .env.example (Safe template pushed to GitHub)
Write-Utf8NoBom -Path ".env.example" -Content @"
PROJECT_NAME="$ProjectName"
APP_HOST="127.0.0.1"
APP_PORT=8000

DB_HOST="localhost"
DB_NAME="default_template_db"
DB_PASSWORD=""
DATABASE_URL="postgresql+asyncpg://postgres:your_password@localhost:5432/default_template_db"

SECRET_KEY="CHANGE_ME_IN_PRODUCTION"
ALGORITHM="HS256"
ACCESS_TOKEN_EXPIRE_MINUTES=60

GEMINI_API_KEY="your_gemini_api_key_here"
GOOGLE_CLIENT_ID="your_google_oauth_client_id"
GOOGLE_CLIENT_SECRET="your_google_oauth_client_secret"

APP_MEDIA_STORAGE="D:/Documents/AppMediaStorage"
"@

# pyproject.toml (PEP 621 Standard + Core vs Optional [ml] + Pytest + Ruff Config)
Write-Utf8NoBom -Path "pyproject.toml" -Content @"
[build-system]
requires = ["setuptools>=68.0", "wheel"]
build-backend = "setuptools.build_meta"

[project]
name = "$ProjectName"
version = "0.1.0"
description = "FastAPI Full-Stack AI & Media Processing Web Platform"
readme = "README.md"
requires-python = ">=3.10"
dependencies = [
    "fastapi>=0.115.0",
    "uvicorn[standard]>=0.32.0",
    "jinja2>=3.1.4",
    "python-multipart>=0.0.17",
    "pydantic-settings>=2.6.0",
    "email-validator>=2.2.0",
    "aiofiles>=24.1.0",
    "sqlalchemy[asyncio]>=2.0.36",
    "greenlet>=3.1.1",
    "aiosqlite>=0.20.0",
    "asyncpg>=0.30.0",
    "alembic>=1.14.0",
    "python-jose[cryptography]>=3.3.0",
    "passlib[bcrypt]>=1.7.4",
    "bcrypt<4.1.0",
    "authlib>=1.3.2",
    "httpx>=0.27.2",
    "google-genai>=0.3.0",
    "numpy>=1.26.4",
    "scipy>=1.14.1",
    "pillow>=11.0.0",
    "opencv-python-headless>=4.10.0.84",
    "soundfile>=0.12.1",
    "pydub>=0.25.1",
    "pandas>=2.2.3",
    "matplotlib>=3.9.2",
    "plotly>=5.24.1"
]

[project.optional-dependencies]
ml = [
    "scikit-image>=0.24.0",
    "einops>=0.8.0",
    "librosa>=0.10.2",
    "torch>=2.5.0",
    "torchvision>=0.20.0",
    "torchaudio>=2.5.0",
    "timm>=1.0.11",
    "transformers>=4.46.0",
    "accelerate>=1.1.0",
    "scikit-learn>=1.5.2"
]
dev = [
    "pytest>=8.3.3",
    "pytest-asyncio>=0.24.0",
    "ruff>=0.7.0"
]

[tool.setuptools.packages.find]
include = ["app*"]

[tool.pytest.ini_options]
minversion = "8.0"
testpaths = ["tests"]
asyncio_mode = "auto"
asyncio_default_fixture_loop_scope = "function"

[tool.ruff]
line-length = 100
target-version = "py311"
"@

# Alembic Configuration (alembic.ini, alembic/script.py.mako, alembic/env.py)
Write-Utf8NoBom -Path "alembic.ini" -Content @'
[alembic]
script_location = alembic
prepend_sys_path = .
version_path_separator = os

[post_write_hooks]

[loggers]
keys = root,sqlalchemy,alembic

[handlers]
keys = console

[formatters]
keys = generic

[logger_root]
level = WARN
handlers = console
qualname =

[logger_sqlalchemy]
level = WARN
handlers =
qualname = sqlalchemy.engine

[logger_alembic]
level = INFO
handlers =
qualname = alembic

[handler_console]
class = StreamHandler
args = (sys.stderr,)
level = NOTSET
formatter = generic

[formatter_generic]
format = %(levelname)-5.5s [%(name)s] %(message)s
datefmt = %H:%M:%S
'@

Write-Utf8NoBom -Path "alembic\script.py.mako" -Content @'
"""${message}

Revision ID: ${up_revision}
Revises: ${down_revision | comma,n}
Create Date: ${create_date}

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
${imports if imports else ""}

# revision identifiers, used by Alembic.
revision: str = ${repr(up_revision)}
down_revision: Union[str, None] = ${repr(down_revision)}
branch_labels: Union[str, Sequence[str], None] = ${repr(branch_labels)}
depends_on: Union[str, Sequence[str], None] = ${repr(depends_on)}


def upgrade() -> None:
    ${upgrades if upgrades else "pass"}


def downgrade() -> None:
    ${downgrades if downgrades else "pass"}
'@

Write-Utf8NoBom -Path "alembic\env.py" -Content @'
import asyncio
from logging.config import fileConfig
from sqlalchemy import pool
from sqlalchemy.engine import Connection
from sqlalchemy.ext.asyncio import async_engine_from_config
from alembic import context

from app.core.config import settings
from app.db.base import Base
# Import all SQLAlchemy models here so Alembic autogenerate detects schema changes
from app.models import user  # noqa: F401

config = context.config
config.set_main_option("sqlalchemy.url", settings.DATABASE_URL)

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

target_metadata = Base.metadata


def run_migrations_offline() -> None:
    url = config.get_main_option("sqlalchemy.url")
    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
        compare_type=True,
    )

    with context.begin_transaction():
        context.run_migrations()


def do_run_migrations(connection: Connection) -> None:
    context.configure(
        connection=connection,
        target_metadata=target_metadata,
        compare_type=True,
        render_as_batch=connection.dialect.name == "sqlite",
    )

    with context.begin_transaction():
        context.run_migrations()


async def run_async_migrations() -> None:
    connectable = async_engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )

    async with connectable.connect() as connection:
        await connection.run_sync(do_run_migrations)

    await connectable.dispose()


def run_migrations_online() -> None:
    asyncio.run(run_async_migrations())


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
'@

# --- 5. Generate Core Backend Code ---
Write-Host "[4/8] Generating FastAPI backend, DB, OAuth, protected /home route, and ML/Media utilities..." -ForegroundColor Yellow

Write-Utf8NoBom -Path "app\core\config.py" -Content @"
from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    PROJECT_NAME: str = "$ProjectName"
    APP_HOST: str = "$AppHost"
    APP_PORT: int = $AppPort

    DB_HOST: str = "$DbHost"
    DB_NAME: str = "$DbName"
    DB_PASSWORD: str = ""
    DATABASE_URL: str = "sqlite+aiosqlite:///./${DbName}.db"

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
"@

Write-Utf8NoBom -Path "app\core\security.py" -Content @'
from datetime import datetime, timedelta, timezone
from jose import jwt
from passlib.context import CryptContext
from app.core.config import settings

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

def verify_password(plain_password: str, hashed_password: str) -> bool:
    return pwd_context.verify(plain_password, hashed_password)

def get_password_hash(password: str) -> str:
    return pwd_context.hash(password)

def create_access_token(subject: str) -> str:
    expire = datetime.now(timezone.utc) + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode = {"exp": expire, "sub": str(subject)}
    return jwt.encode(to_encode, settings.SECRET_KEY, algorithm=settings.ALGORITHM)
'@

Write-Utf8NoBom -Path "app\db\base.py" -Content @'
from sqlalchemy.orm import DeclarativeBase

class Base(DeclarativeBase):
    pass
'@

Write-Utf8NoBom -Path "app\db\session.py" -Content @'
from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker, AsyncSession
from app.core.config import settings

engine = create_async_engine(settings.DATABASE_URL, echo=False)
AsyncSessionLocal = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)

async def get_db():
    async with AsyncSessionLocal() as session:
        yield session
'@

Write-Utf8NoBom -Path "app\models\user.py" -Content @'
from datetime import datetime, timezone
from sqlalchemy import Column, Integer, String, Boolean, DateTime, ForeignKey
from sqlalchemy.orm import relationship
from app.db.base import Base

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True, nullable=False)
    username = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=True)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    oauth_accounts = relationship("OAuthAccount", back_populates="user", cascade="all, delete-orphan")

class OAuthAccount(Base):
    __tablename__ = "oauth_accounts"
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    provider = Column(String, nullable=False)
    provider_user_id = Column(String, index=True, nullable=False)
    access_token = Column(String, nullable=False)
    user = relationship("User", back_populates="oauth_accounts")

class TokenBlacklist(Base):
    __tablename__ = "token_blacklist"
    id = Column(Integer, primary_key=True, index=True)
    token = Column(String, unique=True, index=True, nullable=False)
    blacklisted_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
'@

Write-Utf8NoBom -Path "app\db\init_db.py" -Content @'
from app.db.base import Base
from app.db.session import engine
from app.models import user  # noqa: F401

async def init_models() -> None:
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
'@

Write-Utf8NoBom -Path "app\schemas\auth.py" -Content @'
from pydantic import BaseModel, EmailStr

class UserRegister(BaseModel):
    email: EmailStr
    username: str
    password: str

class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
'@

Write-Utf8NoBom -Path "app\api\v1\auth.py" -Content @'
from fastapi import APIRouter, Depends, HTTPException, Header, Response, Cookie
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.db.session import get_db
from app.models.user import User, TokenBlacklist
from app.schemas.auth import UserRegister, TokenResponse
from app.core.security import get_password_hash, verify_password, create_access_token
from app.core.config import settings

router = APIRouter(prefix="/auth", tags=["Authentication"])

@router.post("/register", status_code=201)
async def register(payload: UserRegister, db: AsyncSession = Depends(get_db)):
    stmt = select(User).where((User.email == payload.email) | (User.username == payload.username))
    existing = (await db.execute(stmt)).scalar_one_or_none()
    if existing:
        raise HTTPException(status_code=400, detail="Email or username already registered")
    new_user = User(
        email=payload.email,
        username=payload.username,
        hashed_password=get_password_hash(payload.password),
    )
    db.add(new_user)
    await db.commit()
    return {"message": "User registered successfully"}

@router.post("/signin", response_model=TokenResponse)
async def signin(
    response: Response,
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: AsyncSession = Depends(get_db),
):
    stmt = select(User).where(User.username == form_data.username)
    user = (await db.execute(stmt)).scalar_one_or_none()
    if not user or not user.hashed_password or not verify_password(form_data.password, user.hashed_password):
        raise HTTPException(status_code=401, detail="Invalid credentials")

    token = create_access_token(subject=user.username)
    response.set_cookie(
        key="access_token",
        value=token,
        httponly=True,
        samesite="lax",
        max_age=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )
    return TokenResponse(access_token=token)

@router.post("/logout")
async def logout(
    response: Response,
    authorization: str = Header(default=""),
    access_token: str | None = Cookie(default=None),
    db: AsyncSession = Depends(get_db),
):
    token = authorization.split(" ", 1)[1] if authorization.startswith("Bearer ") else access_token
    if token:
        db.add(TokenBlacklist(token=token))
        await db.commit()
    response.delete_cookie(key="access_token")
    return {"message": "Logged out successfully"}
'@

# Starlette >= 0.36 / FastAPI >= 0.115 TemplateResponse signature: TemplateResponse(request, name, context)
Write-Utf8NoBom -Path "app\api\web\pages.py" -Content @'
from fastapi import APIRouter, Request, Depends, Cookie
from fastapi.responses import RedirectResponse
from fastapi.templating import Jinja2Templates
from jose import jwt, JWTError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.config import settings
from app.db.session import get_db
from app.models.user import TokenBlacklist

router = APIRouter(tags=["Web Pages"])
templates = Jinja2Templates(directory="frontend/templates")

async def get_authenticated_user(
    access_token: str | None = Cookie(default=None),
    db: AsyncSession = Depends(get_db),
) -> str | None:
    if not access_token:
        return None
    try:
        payload = jwt.decode(access_token, settings.SECRET_KEY, algorithms=[settings.ALGORITHM])
        username: str | None = payload.get("sub")
        if not username:
            return None
        blacklisted = (
            await db.execute(select(TokenBlacklist).where(TokenBlacklist.token == access_token))
        ).scalar_one_or_none()
        return None if blacklisted else username
    except JWTError:
        return None

@router.get("/")
async def index_page(request: Request):
    return templates.TemplateResponse(request, "index.html")

@router.get("/home")
async def home_page(request: Request, username: str | None = Depends(get_authenticated_user)):
    if not username:
        return RedirectResponse(url="/signin", status_code=303)
    return templates.TemplateResponse(request, "home.html", {"username": username})

@router.get("/about")
async def about_page(request: Request):
    return templates.TemplateResponse(request, "about.html")

@router.get("/contact")
async def contact_page(request: Request):
    return templates.TemplateResponse(request, "contact.html")

@router.get("/signin")
async def signin_page(request: Request, username: str | None = Depends(get_authenticated_user)):
    if username:
        return RedirectResponse(url="/home", status_code=303)
    return templates.TemplateResponse(request, "signin.html")

@router.get("/register")
async def register_page(request: Request):
    return templates.TemplateResponse(request, "register.html")
'@

Write-Utf8NoBom -Path "app\utils\ml_models\llm_engine.py" -Content @'
from google import genai
from app.core.config import settings

def get_gemini_client():
    if not settings.GEMINI_API_KEY:
        raise ValueError("GEMINI_API_KEY is missing in .env")
    return genai.Client(api_key=settings.GEMINI_API_KEY)

async def stream_gemini_response(prompt: str):
    client = get_gemini_client()
    response = client.models.generate_content_stream(
        model="gemini-2.5-flash",
        contents=prompt,
    )
    for chunk in response:
        if chunk.text:
            yield chunk.text
'@

Write-Utf8NoBom -Path "app\main.py" -Content @'
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from app.core.config import settings
from app.db.init_db import init_models
from app.api.web.pages import router as web_router
from app.api.v1.auth import router as auth_router

@asynccontextmanager
async def lifespan(app: FastAPI):
    settings.init_directories()
    await init_models()
    yield

app = FastAPI(title=settings.PROJECT_NAME, lifespan=lifespan)

app.mount("/static", StaticFiles(directory="frontend/static"), name="static")
app.include_router(web_router)
app.include_router(auth_router, prefix="/api/v1")
'@

# --- 6. Generate Frontend Templates (Bootstrap 5 + jQuery), CSS, and JS ---
Write-Host "[5/8] Generating Bootstrap 5 Jinja2 templates, signin/register screens, CSS, and jQuery JS..." -ForegroundColor Yellow

Write-Utf8NoBom -Path "frontend\templates\base.html" -Content @'
<!DOCTYPE html>
<html lang="en" data-bs-theme="dark">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{% block title %}FastAPI AI Platform{% endblock %}</title>
    <!-- Local Bootstrap 5 CSS -->
    <link rel="stylesheet" href="{{ url_for('static', path='/vendor/bootstrap/css/bootstrap.min.css') }}">
    <link rel="stylesheet" href="{{ url_for('static', path='/css/main.css') }}">
</head>
<body>
    <nav class="navbar navbar-expand-lg navbar-dark bg-dark border-bottom border-secondary">
        <div class="container">
            <a class="navbar-brand fw-bold text-info" href="/">AI Media Platform</a>
            <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#mainNav">
                <span class="navbar-toggler-icon"></span>
            </button>
            <div class="collapse navbar-collapse" id="mainNav">
                <ul class="navbar-nav me-auto mb-2 mb-lg-0">
                    <li class="nav-item"><a class="nav-link" href="/">Index</a></li>
                    <li class="nav-item"><a class="nav-link" href="/home">Home</a></li>
                    <li class="nav-item"><a class="nav-link" href="/about">About</a></li>
                    <li class="nav-item"><a class="nav-link" href="/contact">Contact</a></li>
                </ul>
                <div class="d-flex align-items-center gap-2" id="authMenu">
                    <a href="/signin" id="btnLogin" class="btn btn-outline-info btn-sm">Sign In</a>
                    <a href="/register" id="btnRegister" class="btn btn-info btn-sm text-dark fw-semibold">Register</a>
                    <span id="userGreeting" class="text-light small me-2" style="display:none;"></span>
                    <button id="btnLogout" onclick="logoutUser()" class="btn btn-outline-danger btn-sm" style="display:none;">Logout</button>
                </div>
            </div>
        </div>
    </nav>

    <main class="container py-5">
        {% block content %}{% endblock %}
    </main>

    <!-- Local jQuery & Bootstrap 5 JS -->
    <script src="{{ url_for('static', path='/vendor/jquery/jquery-3.7.1.min.js') }}"></script>
    <script src="{{ url_for('static', path='/vendor/bootstrap/js/bootstrap.bundle.min.js') }}"></script>
    <script src="{{ url_for('static', path='/js/auth.js') }}"></script>
</body>
</html>
'@

Write-Utf8NoBom -Path "frontend\templates\index.html" -Content @'
{% extends "base.html" %}
{% block title %}Index - FastAPI AI Platform{% endblock %}
{% block content %}
<div class="p-5 mb-4 bg-dark border border-secondary rounded-3">
    <div class="container-fluid py-3">
        <h1 class="display-5 fw-bold text-info">FastAPI AI & Media Platform</h1>
        <p class="col-md-8 fs-5 text-secondary">
            Clean separation of Frontend (Bootstrap 5 + jQuery), Backend REST APIs, PyTorch/OpenCV/Librosa ML Engines, and Dual Storage.
        </p>
        <a href="/signin" class="btn btn-info text-dark fw-semibold me-2">Get Started</a>
        <a href="/about" class="btn btn-outline-light">Learn More</a>
    </div>
</div>
{% endblock %}
'@

Write-Utf8NoBom -Path "frontend\templates\home.html" -Content @'
{% extends "base.html" %}
{% block title %}Home Dashboard - FastAPI AI Platform{% endblock %}
{% block content %}
<div class="d-flex justify-content-between align-items-center mb-3">
    <h2 class="text-info mb-0">Welcome, {{ username }}</h2>
    <span class="badge bg-success">Authenticated Session</span>
</div>
<p class="text-secondary">Manage your audio, image, 2D/3D tensor processing, and Gemini LLM streams here.</p>
<div class="row g-4 mt-2">
    <div class="col-md-4">
        <div class="card bg-dark border-secondary h-100">
            <div class="card-body">
                <h5 class="card-title text-info">Image & Tensor Lab</h5>
                <p class="card-text small text-secondary">OpenCV, Pillow, PyTorch CNN & 2D/3D tensor transformations.</p>
            </div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="card bg-dark border-secondary h-100">
            <div class="card-body">
                <h5 class="card-title text-info">WAV & Audio Studio</h5>
                <p class="card-text small text-secondary">Librosa, SoundFile, TorchAudio processing & media playback.</p>
            </div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="card bg-dark border-secondary h-100">
            <div class="card-body">
                <h5 class="card-title text-info">Gemini & Transformers</h5>
                <p class="card-text small text-secondary">Real-time streaming LLM responses and text classification.</p>
            </div>
        </div>
    </div>
</div>
{% endblock %}
'@

Write-Utf8NoBom -Path "frontend\templates\about.html" -Content @'
{% extends "base.html" %}
{% block title %}About - FastAPI AI Platform{% endblock %}
{% block content %}
<h2 class="text-info mb-3">About This Architecture</h2>
<p class="text-secondary">
    Built with FastAPI, SQLAlchemy Async, Alembic Migrations, Pydantic V2, PyTorch, HuggingFace Transformers, OpenCV, Librosa, Bootstrap 5, and jQuery.
</p>
{% endblock %}
'@

Write-Utf8NoBom -Path "frontend\templates\contact.html" -Content @'
{% extends "base.html" %}
{% block title %}Contact - FastAPI AI Platform{% endblock %}
{% block content %}
<h2 class="text-info mb-3">Contact</h2>
<p class="text-secondary">Reach out to the engineering team for support or API access.</p>
{% endblock %}
'@

Write-Utf8NoBom -Path "frontend\templates\signin.html" -Content @'
{% extends "base.html" %}
{% block title %}Sign In - FastAPI AI Platform{% endblock %}
{% block content %}
<div class="row justify-content-center">
    <div class="col-md-5">
        <div class="card bg-dark border-secondary shadow">
            <div class="card-body p-4">
                <h3 class="card-title text-center mb-4 text-info">Sign In</h3>
                <div id="authAlert" class="alert d-none" role="alert"></div>
                <form id="signinForm">
                    <div class="mb-3">
                        <label for="loginUser" class="form-label">Username</label>
                        <input type="text" class="form-control" id="loginUser" required>
                    </div>
                    <div class="mb-3">
                        <label for="loginPass" class="form-label">Password</label>
                        <input type="password" class="form-control" id="loginPass" required>
                    </div>
                    <button type="submit" class="btn btn-info w-100 fw-semibold text-dark">Sign In</button>
                </form>
                <hr class="my-4 border-secondary">
                <a href="/api/v1/auth/oauth/google" class="btn btn-outline-light w-100 mb-3">
                    Continue with Google OAuth
                </a>
                <p class="text-center small mb-0">
                    Don't have an account? <a href="/register" class="text-info">Register here</a>
                </p>
            </div>
        </div>
    </div>
</div>
{% endblock %}
'@

Write-Utf8NoBom -Path "frontend\templates\register.html" -Content @'
{% extends "base.html" %}
{% block title %}Register - FastAPI AI Platform{% endblock %}
{% block content %}
<div class="row justify-content-center">
    <div class="col-md-5">
        <div class="card bg-dark border-secondary shadow">
            <div class="card-body p-4">
                <h3 class="card-title text-center mb-4 text-info">Create Account</h3>
                <div id="authAlert" class="alert d-none" role="alert"></div>
                <form id="registerForm">
                    <div class="mb-3">
                        <label for="regEmail" class="form-label">Email address</label>
                        <input type="email" class="form-control" id="regEmail" required>
                    </div>
                    <div class="mb-3">
                        <label for="regUser" class="form-label">Username</label>
                        <input type="text" class="form-control" id="regUser" required>
                    </div>
                    <div class="mb-3">
                        <label for="regPass" class="form-label">Password</label>
                        <input type="password" class="form-control" id="regPass" required>
                    </div>
                    <button type="submit" class="btn btn-info w-100 fw-semibold text-dark">Register</button>
                </form>
                <p class="text-center small mt-3 mb-0">
                    Already have an account? <a href="/signin" class="text-info">Sign In</a>
                </p>
            </div>
        </div>
    </div>
</div>
{% endblock %}
'@

Write-Utf8NoBom -Path "frontend\static\css\main.css" -Content @'
body {
    background-color: #0f172a;
    color: #f8fafc;
}
.card {
    border-radius: 0.75rem;
}
'@

Write-Utf8NoBom -Path "frontend\static\js\auth.js" -Content @'
$(document).ready(function () {
    const token = localStorage.getItem("access_token");
    const username = localStorage.getItem("username");

    if (token) {
        $("#btnLogin, #btnRegister").hide();
        $("#btnLogout").show();
        $("#userGreeting").text("Hi, " + (username || "User")).show();
    }

    function showAlert(message, type) {
        $("#authAlert")
            .removeClass("d-none alert-success alert-danger")
            .addClass("alert-" + type)
            .text(message);
    }

    $("#signinForm").on("submit", function (e) {
        e.preventDefault();
        $.ajax({
            url: "/api/v1/auth/signin",
            method: "POST",
            contentType: "application/x-www-form-urlencoded",
            data: {
                username: $("#loginUser").val(),
                password: $("#loginPass").val()
            },
            success: function (data) {
                localStorage.setItem("access_token", data.access_token);
                localStorage.setItem("username", $("#loginUser").val());
                window.location.href = "/home";
            },
            error: function (xhr) {
                const msg = xhr.responseJSON?.detail || "Invalid username or password.";
                showAlert(msg, "danger");
            }
        });
    });

    $("#registerForm").on("submit", function (e) {
        e.preventDefault();
        $.ajax({
            url: "/api/v1/auth/register",
            method: "POST",
            contentType: "application/json",
            data: JSON.stringify({
                email: $("#regEmail").val(),
                username: $("#regUser").val(),
                password: $("#regPass").val()
            }),
            success: function () {
                showAlert("Account created! Redirecting to Sign In...", "success");
                setTimeout(() => { window.location.href = "/signin"; }, 1200);
            },
            error: function (xhr) {
                const msg = xhr.responseJSON?.detail || "Registration failed.";
                showAlert(msg, "danger");
            }
        });
    });
});

function logoutUser() {
    const token = localStorage.getItem("access_token");
    $.ajax({
        url: "/api/v1/auth/logout",
        method: "POST",
        headers: token ? { "Authorization": "Bearer " + token } : {},
        complete: function () {
            localStorage.removeItem("access_token");
            localStorage.removeItem("username");
            window.location.href = "/signin";
        }
    });
}
'@

# --- 7. Generate Tests & Future-Ready Docker Files ---
Write-Host "[6/8] Generating Pytest suite and future-ready Docker files..." -ForegroundColor Yellow

Write-Utf8NoBom -Path "tests\test_auth.py" -Content @'
import pytest
from httpx import AsyncClient, ASGITransport
from app.main import app
from app.db.init_db import init_models

@pytest.mark.asyncio
async def test_pages_and_auth():
    await init_models()
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        for route in ["/", "/about", "/contact", "/signin", "/register"]:
            res = await ac.get(route)
            assert res.status_code == 200

        # Unauthenticated visit to /home must redirect to /signin
        unauth_home = await ac.get("/home")
        assert unauth_home.status_code == 303
        assert unauth_home.headers["location"] == "/signin"

        reg_res = await ac.post("/api/v1/auth/register", json={
            "email": "test@example.com",
            "username": "testuser",
            "password": "Password123!"
        })
        assert reg_res.status_code in [201, 400]

        login_res = await ac.post("/api/v1/auth/signin", data={
            "username": "testuser",
            "password": "Password123!"
        })
        assert login_res.status_code == 200
        token = login_res.json()["access_token"]

        # Authenticated visit to /home succeeds
        auth_home = await ac.get("/home")
        assert auth_home.status_code == 200

        logout_res = await ac.post("/api/v1/auth/logout", headers={"Authorization": f"Bearer {token}"})
        assert logout_res.status_code == 200

        # After logout, /home redirects to /signin again
        post_logout_home = await ac.get("/home")
        assert post_logout_home.status_code == 303
        assert post_logout_home.headers["location"] == "/signin"
'@

Write-Utf8NoBom -Path "Dockerfile" -Content @'
FROM python:3.11-slim
WORKDIR /code
RUN apt-get update && apt-get install -y --no-install-recommends build-essential libsndfile1 ffmpeg libgl1 libglib2.0-0 && rm -rf /var/lib/apt/lists/*
COPY pyproject.toml alembic.ini .
RUN pip install --no-cache-dir .
COPY ./alembic /code/alembic
COPY ./app /code/app
COPY ./frontend /code/frontend
RUN mkdir -p /code/InternalStorage /data/AppMediaStorage
EXPOSE 8000
CMD ["sh", "-c", "alembic upgrade head && uvicorn app.main:app --host 0.0.0.0 --port 8000"]
'@

Write-Utf8NoBom -Path "docker-compose.yml" -Content @"
version: "3.9"
services:
  web:
    build: .
    ports:
      - "${AppPort}:8000"
    env_file:
      - .env
    volumes:
      - ./InternalStorage:/code/InternalStorage
      - D:/Documents/AppMediaStorage:/data/AppMediaStorage
"@

$ReadmeContent = @"
# $ProjectName
FastAPI Full-Stack AI & Media Processing Platform.

## Alembic Database Migrations
- **First-time setup** (already run by this script):
  alembic revision --autogenerate -m "initial_schema"
  alembic upgrade head
- **Next time onwards** (whenever you edit models in `app/models/`):
  alembic revision --autogenerate -m "describe_your_change"
  alembic upgrade head
"@
Write-Utf8NoBom -Path "README.md" -Content $ReadmeContent

# --- 8. Storage Cleanup, D: Drive Offloading, Venv Setup, DB Check & Initial Migration ---
Write-Host "[7/8] Configuring D: drive storage, clearing C: pip cache, and setting up environment..." -ForegroundColor Yellow

# 1. Create high-storage cache & temp folders on D: drive FIRST (before installing anything)
New-Item -ItemType Directory -Force -Path "D:\PipCache", "D:\PipTemp", "D:\HuggingFaceCache" | Out-Null

# Route pip cache, temp build folders, and HuggingFace model weights to D: drive
$env:PIP_CACHE_DIR = "D:\PipCache"
$env:TEMP = "D:\PipTemp"
$env:TMP = "D:\PipTemp"
$env:HF_HOME = "D:\HuggingFaceCache"

[Environment]::SetEnvironmentVariable("PIP_CACHE_DIR", "D:\PipCache", "User")
[Environment]::SetEnvironmentVariable("TEMP", "D:\PipTemp", "User")
[Environment]::SetEnvironmentVariable("TMP", "D:\PipTemp", "User")
[Environment]::SetEnvironmentVariable("HF_HOME", "D:\HuggingFaceCache", "User")

# 2. Clear any leftover pip cache on C: drive and check free disk space
python -m pip cache purge 2>$null
Remove-Item -Path "$env:LOCALAPPDATA\pip\Cache" -Recurse -Force -ErrorAction SilentlyContinue
Get-PSDrive C, D | Select-Object Name, @{N="FreeGB";E={[math]::Round($_.Free/1GB,2)}}

# 3. Create and activate the local virtual environment
python -m venv .venv
& .\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip

# 4. Install dependencies (all downloads & temp builds go to D:\PipCache and D:\PipTemp)
if ($InstallMlChoice -match "^[Yy]$") {
    Write-Host "Installing lightweight CPU PyTorch + core & ML dependencies on D: cache..." -ForegroundColor Yellow
    pip install torch torchvision torchaudio --index-url https://pytorch.org
    pip install -e ".[dev,ml]"
} else {
    Write-Host "Installing lightweight core + dev dependencies (add ML later via: pip install -e '.[ml]')..." -ForegroundColor Yellow
    pip install -e ".[dev]"
}

# 5. Auto-create PostgreSQL database if PostgreSQL was chosen
if ($DbEngineChoice -eq "2") {
    Write-Host "Ensuring PostgreSQL database '$DbName' exists..." -ForegroundColor Yellow
@'
import asyncio
import asyncpg
from app.core.config import settings

base_url, db_name = settings.DATABASE_URL.replace("+asyncpg", "").rsplit("/", 1)

async def ensure_db():
    conn = await asyncpg.connect(f"{base_url}/postgres")
    exists = await conn.fetchval("SELECT 1 FROM pg_database WHERE datname = $1", db_name)
    if not exists:
        await conn.execute(f'CREATE DATABASE "{db_name}"')
        print(f"Created PostgreSQL database: {db_name}")
    else:
        print(f"PostgreSQL database already exists: {db_name}")
    await conn.close()

asyncio.run(ensure_db())
'@ | python -
}

# 6. First-time initial Alembic migration & schema creation
Write-Host "Running first-time Alembic initial migration..." -ForegroundColor Yellow
alembic revision --autogenerate -m "initial_schema"
alembic upgrade head

# 7. Clean temporary build folder on D: and run Pytest verification
Remove-Item -Path "D:\PipTemp\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Running Pytest verification..." -ForegroundColor Yellow
pytest

# --- 9. Initialize Git & Auto-Create or Push to GitHub ---
Write-Host "[8/8] Initializing Git repository and verifying secret safety..." -ForegroundColor Yellow



# --- 9. Initialize Git & Auto-Create or Push to GitHub ---
Write-Host "[8/8] Initializing Git repository and verifying secret safety..." -ForegroundColor Yellow

if (!(Test-Path -Path ".git")) {
    git init
    git branch -M main
}
git add .

$StagedFiles = git diff --cached --name-only
if ($StagedFiles -contains ".env") {
    Write-Error "SECURITY ALERT: .env was staged! Aborting commit."
    exit 1
}

git commit -m "chore: scaffold FastAPI AI platform with Async Alembic migrations, protected /home, local Bootstrap 5, jQuery, and tests"

if ($AutoCreateRepo) {
    Write-Host "Creating $RepoVisibility GitHub repository '$ProjectName' and pushing via gh CLI..." -ForegroundColor Green
    gh repo create $ProjectName --$RepoVisibility --source=. --remote=origin --push
} elseif (-not [string]::IsNullOrWhiteSpace($GitHubRepoUrl)) {
    $ExistingRemotes = git remote
    if ($ExistingRemotes -contains "origin") {
        git remote set-url origin $GitHubRepoUrl
    } else {
        git remote add origin $GitHubRepoUrl
    }
    Write-Host "Pushing clean codebase to GitHub..." -ForegroundColor Green
    git push -u origin main
} else {
    Write-Host "Skipped GitHub remote push. You can push later with: git remote add origin <URL> && git push -u origin main" -ForegroundColor Cyan
}

# --- 10. Launch Browser & Start FastAPI Server ---
$AppUrl = "http://${AppHost}:${AppPort}"
Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host "   Setup Complete!" -ForegroundColor Green
Write-Host "   App URL: $AppUrl" -ForegroundColor White
Write-Host "   Docs URL: $AppUrl/docs" -ForegroundColor White
Write-Host "   Alembic Migrate: alembic revision --autogenerate -m 'msg'; alembic upgrade head" -ForegroundColor Gray
Write-Host "   Manual Start: .\.venv\Scripts\Activate.ps1; uvicorn app.main:app --host $AppHost --port $AppPort --reload" -ForegroundColor Gray
Write-Host "=====================================================" -ForegroundColor Green

$LaunchNow = Read-Host "`nStart FastAPI server and open in your default browser now? (Y/N, default: Y)"
if ([string]::IsNullOrWhiteSpace($LaunchNow) -or $LaunchNow -match "^[Yy]$") {
    Write-Host "Opening $AppUrl in browser and starting Uvicorn server (Press Ctrl+C to stop)..." -ForegroundColor Cyan
    Start-Process $AppUrl
    uvicorn app.main:app --host $AppHost --port $AppPort --reload
}