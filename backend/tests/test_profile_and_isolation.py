"""Tests for onboarding, goal calculations, profile editing, isolation, export, and deletion."""

from fastapi.testclient import TestClient


def _register_and_headers(client: TestClient, email: str, lang: str = "en") -> dict[str, str]:
    resp = client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "password": "SecurePassWord99",
            "consent_accepted": True,
            "preferred_language": lang,
        },
    )
    assert resp.status_code == 201
    token = resp.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_onboarding_and_deterministic_goal_calculation(test_client: TestClient) -> None:
    headers = _register_and_headers(test_client, "ravi@example.com", lang="hi")

    onboarding_payload = {
        "display_name": "Ravi Kumar",
        "age": 26,
        "height_cm": 175.0,
        "current_weight_kg": 62.0,
        "target_weight_kg": 68.0,
        "biological_sex": "male",
        "activity_level": "moderately_active",
        "experience_level": "beginner",
        "workout_days_per_week": 4,
        "goal_type": "weight_gain",
        "dietary_preference": "eggetarian",
        "food_allergies": ["Peanut", "peanut"],
        "food_restrictions": ["No beef"],
        "preferred_language": "hi",
        "daily_food_budget_inr": 250.0,
        "workout_location": "home",
        "available_equipment": ["Dumbbells", "Resistance band"],
    }

    resp = test_client.put("/api/v1/profile/onboarding", headers=headers, json=onboarding_payload)
    assert resp.status_code == 200
    data = resp.json()

    assert data["user"]["onboarding_completed"] is True
    assert data["profile"]["display_name"] == "Ravi Kumar"
    assert data["preferences"]["food_allergies"] == ["Peanut"]
    assert data["preferences"]["preferred_language"] == "hi"

    goal = data["active_goal"]
    # Mifflin-St Jeor male: 10*62 + 6.25*175 - 5*26 + 5 = 620 + 1093.75 - 130 + 5 = 1589
    assert goal["bmr_estimate"] == 1589
    assert goal["tdee_estimate"] == round(1589 * 1.55)
    assert goal["calorie_target"] == goal["tdee_estimate"] + 300
    assert goal["water_ml_target"] > 1800
    assert "not medical prescriptions" in goal["disclaimer"]


def test_profile_edit_recalculates_goal_and_preserves_user_isolation(test_client: TestClient) -> None:
    headers_a = _register_and_headers(test_client, "usera@example.com")
    headers_b = _register_and_headers(test_client, "userb@example.com")

    test_client.put(
        "/api/v1/profile/onboarding",
        headers=headers_a,
        json={
            "display_name": "User A",
            "age": 30,
            "height_cm": 165,
            "current_weight_kg": 72,
            "target_weight_kg": 64,
            "biological_sex": "female",
            "activity_level": "lightly_active",
            "experience_level": "intermediate",
            "workout_days_per_week": 3,
            "goal_type": "weight_loss",
            "dietary_preference": "vegetarian",
            "preferred_language": "te",
            "workout_location": "gym",
        },
    )

    # User B has not onboarded yet and must NOT see User A's profile
    profile_b = test_client.get("/api/v1/profile", headers=headers_b)
    assert profile_b.status_code == 200
    assert profile_b.json()["user"]["email"] == "userb@example.com"
    assert profile_b.json()["profile"] is None
    assert profile_b.json()["active_goal"] is None

    # User A switches goal to maintenance & updates language
    patch_resp = test_client.patch(
        "/api/v1/profile",
        headers=headers_a,
        json={"goal_type": "maintenance", "preferred_language": "en"},
    )
    assert patch_resp.status_code == 200
    updated_a = patch_resp.json()
    assert updated_a["active_goal"]["goal_type"] == "maintenance"
    assert updated_a["active_goal"]["calorie_target"] == updated_a["active_goal"]["tdee_estimate"]
    assert updated_a["preferences"]["preferred_language"] == "en"

    # Notifications toggle
    notif_resp = test_client.patch(
        "/api/v1/profile/notifications",
        headers=headers_a,
        json={"water_reminders_enabled": False},
    )
    assert notif_resp.status_code == 200
    assert notif_resp.json()["water_reminders_enabled"] is False


def test_data_export_and_account_deletion(test_client: TestClient) -> None:
    headers = _register_and_headers(test_client, "delete_me@example.com")
    test_client.put(
        "/api/v1/profile/onboarding",
        headers=headers,
        json={
            "display_name": "Meera",
            "age": 24,
            "height_cm": 160,
            "current_weight_kg": 55,
            "target_weight_kg": 55,
            "biological_sex": "prefer_not_to_say",
            "activity_level": "sedentary",
            "experience_level": "beginner",
            "workout_days_per_week": 2,
            "goal_type": "maintenance",
            "dietary_preference": "jain",
            "preferred_language": "en",
            "workout_location": "home",
        },
    )

    export_resp = test_client.get("/api/v1/profile/export", headers=headers)
    assert export_resp.status_code == 200
    exported = export_resp.json()
    assert exported["user"]["email"] == "delete_me@example.com"
    assert len(exported["consents"]) == 1
    assert len(exported["goals_history"]) == 1
    assert "password_hash" not in str(exported)
    assert "sex-neutral midpoint" in exported["goals_history"][0]["recommendation_summary"]

    del_resp = test_client.delete("/api/v1/profile/account", headers=headers)
    assert del_resp.status_code == 200
    assert del_resp.json()["status"] == "account_deleted"

    # Token is immediately rejected after deletion
    after_del = test_client.get("/api/v1/auth/me", headers=headers)
    assert after_del.status_code == 401
