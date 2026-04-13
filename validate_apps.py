#!/usr/bin/env python3
"""Validate the apps.json file for the Anura OS App Store.

Checks:
  - Valid JSON syntax
  - Top-level structure (must have "name" and "apps" array)
  - Required fields on every app entry: id, name, description, version, icon, url
  - Field types (all required fields must be non-empty strings)
  - URL validity for icon and url fields
"""

import json
import sys
from urllib.parse import urlparse

REQUIRED_APP_FIELDS = ["id", "name", "description", "version", "icon", "url"]
URL_FIELDS = ["icon", "url"]
APPS_JSON_PATH = "apps.json"


def is_valid_url(value: str) -> bool:
    """Return True if *value* looks like a valid HTTP(S) URL."""
    try:
        result = urlparse(value)
        return result.scheme in ("http", "https") and bool(result.netloc)
    except Exception:
        return False


def validate(path: str) -> list[str]:
    """Validate *path* and return a list of error strings (empty == success)."""
    errors: list[str] = []

    # --- 1. Read & parse JSON ------------------------------------------------
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    except FileNotFoundError:
        return [f"File not found: {path}"]
    except json.JSONDecodeError as exc:
        return [f"Invalid JSON: {exc}"]

    # --- 2. Top-level structure -----------------------------------------------
    if not isinstance(data, dict):
        return [f"Top-level value must be an object, got {type(data).__name__}"]

    if "name" not in data:
        errors.append("Missing top-level field: 'name'")
    elif not isinstance(data["name"], str) or not data["name"].strip():
        errors.append("Top-level 'name' must be a non-empty string")

    if "apps" not in data:
        errors.append("Missing top-level field: 'apps'")
        return errors  # nothing more to check without an apps array

    if not isinstance(data["apps"], list):
        errors.append(
            f"'apps' must be an array, got {type(data['apps']).__name__}"
        )
        return errors

    if len(data["apps"]) == 0:
        errors.append("'apps' array is empty; expected at least one app entry")

    # --- 3. Per-app validation ------------------------------------------------
    seen_ids: set[str] = set()

    for idx, app in enumerate(data["apps"]):
        prefix = f"apps[{idx}]"

        if not isinstance(app, dict):
            errors.append(f"{prefix}: entry must be an object, got {type(app).__name__}")
            continue

        # Required fields
        for field in REQUIRED_APP_FIELDS:
            if field not in app:
                errors.append(f"{prefix}: missing required field '{field}'")
            elif not isinstance(app[field], str):
                errors.append(
                    f"{prefix}.{field}: expected a string, "
                    f"got {type(app[field]).__name__}"
                )
            elif not app[field].strip():
                errors.append(f"{prefix}.{field}: must not be empty")

        # URL validation
        for field in URL_FIELDS:
            if field in app and isinstance(app[field], str) and app[field].strip():
                if not is_valid_url(app[field]):
                    errors.append(
                        f"{prefix}.{field}: invalid URL '{app[field]}'"
                    )

        # Duplicate id check
        app_id = app.get("id")
        if isinstance(app_id, str) and app_id.strip():
            if app_id in seen_ids:
                errors.append(f"{prefix}: duplicate id '{app_id}'")
            seen_ids.add(app_id)

    return errors


def main() -> None:
    path = sys.argv[1] if len(sys.argv) > 1 else APPS_JSON_PATH
    errors = validate(path)

    if errors:
        print(f"Validation FAILED with {len(errors)} error(s):\n")
        for i, err in enumerate(errors, 1):
            print(f"  {i}. {err}")
        sys.exit(1)
    else:
        print("Validation PASSED: apps.json is valid.")
        sys.exit(0)


if __name__ == "__main__":
    main()
