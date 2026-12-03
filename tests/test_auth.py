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