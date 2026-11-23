import json
import logging
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import jwt

log = logging.getLogger("pets.push")

_access_token = ""
_access_until = 0
_project_id = ""


def _account() -> dict | None:
    path = Path(os.environ.get("FIREBASE_SERVICE_ACCOUNT", "/data/firebase-service-account.json"))
    if not path.is_file():
        return None
    try:
        return json.loads(path.read_text())
    except json.JSONDecodeError:
        log.exception("Файл ключа Firebase не читается")
        return None


def _google_token(account: dict) -> str | None:
    global _access_token, _access_until, _project_id
    now = int(time.time())
    _project_id = str(account.get("project_id") or "")
    if _access_token and now < _access_until - 60 and _project_id:
        return _access_token
    try:
        assertion = jwt.encode(
            {
                "iss": account["client_email"],
                "scope": "https://www.googleapis.com/auth/firebase.messaging",
                "aud": "https://oauth2.googleapis.com/token",
                "iat": now,
                "exp": now + 3600,
            },
            account["private_key"],
            algorithm="RS256",
        )
    except (KeyError, TypeError):
        log.exception("В ключе Firebase нет почты сервисного аккаунта или private_key")
        return None
    body = urllib.parse.urlencode(
        {
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": assertion,
        }
    ).encode()
    request = urllib.request.Request(
        "https://oauth2.googleapis.com/token",
        data=body,
        headers={"content-type": "application/x-www-form-urlencoded"},
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            payload = json.loads(response.read().decode())
    except urllib.error.URLError:
        log.exception("Не удалось получить доступ к Firebase")
        return None
    token = payload.get("access_token")
    if not isinstance(token, str) or not token:
        log.error("Firebase не выдал токен доступа")
        return None
    _access_token = token
    _access_until = now + int(payload.get("expires_in") or 3600)
    return token


def send_chat_push(
    *,
    fcm_token: str | None,
    enabled: bool,
    recipient_id: str,
    title: str,
    body: str,
    data: dict,
) -> None:
    if not enabled or not fcm_token:
        return
    account = _account()
    if account is None:
        log.info("Пуш пропущен: на сервере нет ключа Firebase")
        return
    access = _google_token(account)
    project_id = str(account.get("project_id") or _project_id)
    if not access or not project_id:
        log.error("Пуш не отправлен пользователю %s: нет доступа к Firebase", recipient_id)
        return
    payload = {
        "message": {
            "token": fcm_token,
            "notification": {"title": title, "body": body},
            "data": {key: "" if value is None else str(value) for key, value in data.items()},
            "android": {
                "priority": "HIGH",
                "notification": {"channel_id": "chats"},
            },
        }
    }
    request = urllib.request.Request(
        f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send",
        data=json.dumps(payload).encode(),
        headers={
            "authorization": f"Bearer {access}",
            "content-type": "application/json; charset=utf-8",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            response.read()
        log.info("Пуш отправлен пользователю %s", recipient_id)
    except urllib.error.HTTPError as error:
        details = error.read().decode(errors="replace")[:500]
        log.error(
            "Пуш не отправлен пользователю %s: HTTP %s %s",
            recipient_id,
            error.code,
            details,
        )
    except urllib.error.URLError:
        log.exception("Пуш не отправлен пользователю %s", recipient_id)
