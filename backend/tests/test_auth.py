"""Authentication, session rotation, logout, and rate-limit tests."""

from fastapi.testclient import TestClient

from app.core.config import get_settings


def test_register_requires_explicit_consent(test_client: TestClient) -> None:
    resp = test_client.post(
        "/api/v1/auth/register",
        json={
            "email": "noconsent@example.com",
            "password": "StrongPassword123",
            "consent_accepted": False,
        },
    )
    assert resp.status_code == 422


def test_register_login_refresh_and_logout_lifecycle(test_client: TestClient) -> None:
    reg_resp = test_client.post(
        "/api/v1/auth/register",
        json={
            "email": "Asha@Example.com",
            "password": "StrongPassword123",
            "consent_accepted": True,
            "preferred_language": "te",
        },
    )
    assert reg_resp.status_code == 201
    reg_data = reg_resp.json()
    assert reg_data["user"]["email"] == "asha@example.com"
    assert reg_data["user"]["onboarding_completed"] is False
    assert reg_data["access_token"]
    assert reg_data["refresh_token"]

    # Duplicate email returns 409
    dup_resp = test_client.post(
        "/api/v1/auth/register",
        json={
            "email": "asha@example.com",
            "password": "StrongPassword123",
            "consent_accepted": True,
        },
    )
    assert dup_resp.status_code == 409

    # Wrong password rejected
    bad_login = test_client.post(
        "/api/v1/auth/login",
        json={"email": "asha@example.com", "password": "WrongPassword"},
    )
    assert bad_login.status_code == 401

    # Valid login works
    login_resp = test_client.post(
        "/api/v1/auth/login",
        json={"email": "asha@example.com", "password": "StrongPassword123"},
    )
    assert login_resp.status_code == 200
    tokens = login_resp.json()

    # /auth/me works with access token
    me_resp = test_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {tokens['access_token']}"},
    )
    assert me_resp.status_code == 200
    assert me_resp.json()["email"] == "asha@example.com"

    # Refresh rotates token and invalidates old refresh token
    refresh_resp = test_client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert refresh_resp.status_code == 200
    rotated = refresh_resp.json()
    assert rotated["refresh_token"] != tokens["refresh_token"]

    replay_resp = test_client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert replay_resp.status_code == 401

    # Logout revokes session
    logout_resp = test_client.post(
        "/api/v1/auth/logout",
        headers={"Authorization": f"Bearer {rotated['access_token']}"},
        json={"refresh_token": rotated["refresh_token"]},
    )
    assert logout_resp.status_code == 200

    post_logout_me = test_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {rotated['access_token']}"},
    )
    assert post_logout_me.status_code == 401


def test_auth_rate_limiting(test_client: TestClient) -> None:
    limit = get_settings().auth_rate_limit_per_minute
    for _ in range(limit):
        resp = test_client.post(
            "/api/v1/auth/login",
            json={"email": "nobody@example.com", "password": "bad"},
        )
        assert resp.status_code == 401

    blocked = test_client.post(
        "/api/v1/auth/login",
        json={"email": "nobody@example.com", "password": "bad"},
    )
    assert blocked.status_code == 429
