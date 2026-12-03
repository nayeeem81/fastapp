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