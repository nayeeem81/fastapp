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