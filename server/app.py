import base64
import binascii
import hashlib
import json
import os
import secrets
import sqlite3
import time
import uuid
from pathlib import Path

import jwt
from fastapi import FastAPI, File, Header, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field

from breed_recognize import recognize_breed_bytes, yandex_configured
from push import send_chat_push

DATA = Path(os.environ.get("DATA_DIR", "/data"))
FILES = DATA / "files"
DB_PATH = DATA / "pets.db"
SECRET = os.environ.get("JWT_SECRET", "")
PUBLIC_BASE = os.environ.get("PUBLIC_BASE", "https://aigardener.com.ru/pets").rstrip("/")

app = FastAPI(title="Поиск животных")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def db() -> sqlite3.Connection:
    connection = sqlite3.connect(DB_PATH)
    connection.row_factory = sqlite3.Row
    return connection


def init_db() -> None:
    DATA.mkdir(parents=True, exist_ok=True)
    FILES.mkdir(parents=True, exist_ok=True)
    with db() as connection:
        connection.executescript(
            """
            CREATE TABLE IF NOT EXISTS users (
              id TEXT PRIMARY KEY,
              email TEXT NOT NULL UNIQUE,
              name TEXT NOT NULL,
              phone TEXT,
              photo_url TEXT,
              password_hash TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS announcements (
              id TEXT PRIMARY KEY,
              author_id TEXT NOT NULL,
              payload TEXT NOT NULL,
              created_at TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS threads (
              id TEXT PRIMARY KEY,
              announcement_id TEXT NOT NULL,
              author_id TEXT NOT NULL,
              participant_id TEXT NOT NULL,
              author_name TEXT NOT NULL,
              participant_name TEXT NOT NULL,
              announcement_title TEXT NOT NULL,
              last_message TEXT,
              updated_at TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS messages (
              id TEXT PRIMARY KEY,
              thread_id TEXT NOT NULL,
              sender_id TEXT NOT NULL,
              text TEXT,
              image_url TEXT,
              created_at TEXT NOT NULL
            );
            """
        )
        _ensure_user_columns(connection)


def _ensure_user_columns(connection: sqlite3.Connection) -> None:
    columns = {row["name"] for row in connection.execute("PRAGMA table_info(users)")}
    if "fcm_token" not in columns:
        connection.execute("ALTER TABLE users ADD COLUMN fcm_token TEXT")
    if "notifications_enabled" not in columns:
        connection.execute(
            "ALTER TABLE users ADD COLUMN notifications_enabled INTEGER NOT NULL DEFAULT 1"
        )


@app.on_event("startup")
def startup() -> None:
    if not SECRET:
        raise RuntimeError("JWT_SECRET не задан")
    init_db()


def hash_password(password: str, salt: bytes | None = None) -> str:
    salt = salt or secrets.token_bytes(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), salt, 200_000)
    return f"{salt.hex()}:{digest.hex()}"


def password_ok(password: str, stored: str) -> bool:
    salt_hex, _digest = stored.split(":", 1)
    return secrets.compare_digest(hash_password(password, bytes.fromhex(salt_hex)), stored)


def token_for(user_id: str) -> str:
    return jwt.encode({"sub": user_id, "exp": int(time.time()) + 60 * 60 * 24 * 30}, SECRET, algorithm="HS256")


def user_id_from(authorization: str | None) -> str:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(401, "Войдите в аккаунт")
    try:
        payload = jwt.decode(authorization.removeprefix("Bearer "), SECRET, algorithms=["HS256"])
    except jwt.PyJWTError as error:
        raise HTTPException(401, "Сессия устарела. Войдите снова") from error
    subject = payload.get("sub")
    if not isinstance(subject, str) or not subject:
        raise HTTPException(401, "Сессия устарела. Войдите снова")
    return subject


def user_json(row: sqlite3.Row) -> dict:
    return {
        "id": row["id"],
        "name": row["name"],
        "phone": row["phone"],
        "email": row["email"],
        "photoUrl": row["photo_url"],
        "notificationsEnabled": bool(row["notifications_enabled"]),
    }


class RegisterBody(BaseModel):
    name: str
    email: str
    password: str
    phone: str | None = None


class LoginBody(BaseModel):
    email: str
    password: str


class ProfileBody(BaseModel):
    name: str
    phone: str | None = None


class StatusBody(BaseModel):
    status: str


class ThreadBody(BaseModel):
    announcementId: str
    authorId: str
    participantId: str
    authorName: str
    participantName: str = ""
    announcementTitle: str


class RecognizeBreedBody(BaseModel):
    """Тот же формат, что у ИИ-садовника /v1/recognize."""

    imageBase64: str = Field(min_length=1)
    mimeType: str = "image/jpeg"


class MessageBody(BaseModel):
    text: str | None = None
    imageUrl: str | None = None


class FcmTokenBody(BaseModel):
    token: str = ""
    enabled: bool = True


@app.get("/health")
def health() -> dict:
    return {"ok": True}


@app.post("/auth/register")
def register(body: RegisterBody) -> dict:
    name = body.name.strip()
    email = body.email.strip().lower()
    if len(name) < 2:
        raise HTTPException(400, "Укажите имя")
    if "@" not in email or len(body.password) < 6:
        raise HTTPException(400, "Укажите почту и пароль не короче 6 символов")
    user_id = str(uuid.uuid4())
    phone = body.phone.strip() if body.phone and body.phone.strip() else None
    try:
        with db() as connection:
            connection.execute(
                "INSERT INTO users (id, email, name, phone, photo_url, password_hash) VALUES (?, ?, ?, ?, NULL, ?)",
                (user_id, email, name, phone, hash_password(body.password)),
            )
            row = connection.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
    except sqlite3.IntegrityError as error:
        raise HTTPException(409, "Такая почта уже зарегистрирована") from error
    return {"token": token_for(user_id), "user": user_json(row)}


@app.post("/auth/login")
def login(body: LoginBody) -> dict:
    email = body.email.strip().lower()
    with db() as connection:
        row = connection.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
    if row is None or not password_ok(body.password, row["password_hash"]):
        raise HTTPException(401, "Неверная почта или пароль")
    return {"token": token_for(row["id"]), "user": user_json(row)}


@app.get("/auth/me")
def me(authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    with db() as connection:
        row = connection.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
    if row is None:
        raise HTTPException(401, "Сессия устарела. Войдите снова")
    return user_json(row)


@app.patch("/auth/me")
def update_me(body: ProfileBody, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    name = body.name.strip()
    if len(name) < 2:
        raise HTTPException(400, "Укажите имя")
    phone = body.phone.strip() if body.phone and body.phone.strip() else None
    with db() as connection:
        connection.execute("UPDATE users SET name = ?, phone = ? WHERE id = ?", (name, phone, user_id))
        row = connection.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
    return user_json(row)


@app.post("/users/fcm-token")
def save_fcm_token(body: FcmTokenBody, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    token = body.token.strip() or None
    with db() as connection:
        connection.execute(
            "UPDATE users SET fcm_token = ?, notifications_enabled = ? WHERE id = ?",
            (token, 1 if body.enabled else 0, user_id),
        )
    return {"ok": True, "enabled": body.enabled}


@app.delete("/users/fcm-token")
def delete_fcm_token(authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    with db() as connection:
        connection.execute("UPDATE users SET fcm_token = NULL WHERE id = ?", (user_id,))
    return {"ok": True}


@app.get("/announcements")
def list_announcements(authorization: str | None = Header(default=None)) -> list:
    user_id_from(authorization)
    with db() as connection:
        rows = connection.execute("SELECT payload FROM announcements").fetchall()
    return [json.loads(row["payload"]) for row in rows]


@app.put("/announcements/{announcement_id}")
def save_announcement(announcement_id: str, payload: dict, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    if payload.get("authorId") != user_id or payload.get("id") != announcement_id:
        raise HTTPException(403, "Можно публиковать только свои объявления")
    created_at = str(payload.get("createdAt") or "")
    with db() as connection:
        existing = connection.execute("SELECT author_id FROM announcements WHERE id = ?", (announcement_id,)).fetchone()
        if existing is not None and existing["author_id"] != user_id:
            raise HTTPException(403, "Можно менять только свои объявления")
        connection.execute(
            """
            INSERT INTO announcements (id, author_id, payload, created_at)
            VALUES (?, ?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET payload = excluded.payload
            """,
            (announcement_id, user_id, json.dumps(payload, ensure_ascii=False), created_at),
        )
    return payload


@app.patch("/announcements/{announcement_id}/status")
def update_status(announcement_id: str, body: StatusBody, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    if body.status not in {"active", "resolved"}:
        raise HTTPException(400, "Неизвестный статус")
    with db() as connection:
        row = connection.execute("SELECT author_id, payload FROM announcements WHERE id = ?", (announcement_id,)).fetchone()
        if row is None:
            raise HTTPException(404, "Объявление не найдено")
        if row["author_id"] != user_id:
            raise HTTPException(403, "Статус может сменить только автор")
        payload = json.loads(row["payload"])
        payload["status"] = body.status
        connection.execute("UPDATE announcements SET payload = ? WHERE id = ?", (json.dumps(payload, ensure_ascii=False), announcement_id))
    return payload


@app.delete("/announcements/{announcement_id}")
def delete_announcement(announcement_id: str, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    with db() as connection:
        row = connection.execute(
            "SELECT author_id FROM announcements WHERE id = ?",
            (announcement_id,),
        ).fetchone()
        if row is None:
            raise HTTPException(404, "Объявление не найдено")
        if row["author_id"] != user_id:
            raise HTTPException(403, "Удалить можно только своё объявление")
        connection.execute("DELETE FROM announcements WHERE id = ?", (announcement_id,))
    return {"ok": True}


@app.post("/uploads")
async def upload(file: UploadFile = File(...), authorization: str | None = Header(default=None)) -> dict:
    user_id_from(authorization)
    data = await file.read()
    if not data or len(data) > 8 * 1024 * 1024:
        raise HTTPException(400, "Фото должно быть не больше 8 МБ")
    name = f"{uuid.uuid4().hex}.jpg"
    (FILES / name).write_bytes(data)
    return {"url": f"{PUBLIC_BASE}/files/{name}"}


@app.post("/recognize-breed")
def recognize_breed(
    body: RecognizeBreedBody,
    authorization: str | None = Header(default=None),
) -> dict:
    """Серверный fallback: Yandex vision LLM (как у ИИ-садовника)."""
    user_id_from(authorization)
    if not yandex_configured():
        raise HTTPException(503, "Серверное распознавание не настроено")
    try:
        image_bytes = base64.b64decode(body.imageBase64, validate=False)
    except (binascii.Error, ValueError) as error:
        raise HTTPException(400, "Фото передано не целиком") from error
    if not image_bytes or len(image_bytes) > 3_500_000:
        raise HTTPException(400, "Фото слишком большое или пустое")
    try:
        result = recognize_breed_bytes(image_bytes, body.mimeType)
    except ValueError as error:
        raise HTTPException(400, str(error)) from error
    except RuntimeError as error:
        raise HTTPException(502, "Сервис распознавания временно недоступен") from error
    if result is None:
        return {"breed": None, "confidence": 0.0, "species": None}
    return result


@app.get("/files/{name}")
def download(name: str) -> FileResponse:
    if "/" in name or ".." in name:
        raise HTTPException(404, "Файл не найден")
    path = FILES / name
    if not path.is_file():
        raise HTTPException(404, "Файл не найден")
    return FileResponse(path, media_type="image/jpeg")


def thread_json(row: sqlite3.Row, user_id: str) -> dict:
    peer = row["participant_name"] if user_id == row["author_id"] else row["author_name"]
    return {
        "id": row["id"],
        "announcementId": row["announcement_id"],
        "authorId": row["author_id"],
        "participantId": row["participant_id"],
        "peerName": peer or "Пользователь",
        "announcementTitle": row["announcement_title"],
        "lastMessage": row["last_message"],
        "updatedAt": row["updated_at"],
    }


def load_thread(connection: sqlite3.Connection, thread_id: str, user_id: str) -> sqlite3.Row:
    row = connection.execute("SELECT * FROM threads WHERE id = ?", (thread_id,)).fetchone()
    if row is None or user_id not in {row["author_id"], row["participant_id"]}:
        raise HTTPException(404, "Переписка не найдена")
    return row


@app.get("/threads")
def list_threads(authorization: str | None = Header(default=None)) -> list:
    user_id = user_id_from(authorization)
    with db() as connection:
        rows = connection.execute(
            "SELECT * FROM threads WHERE author_id = ? OR participant_id = ? ORDER BY updated_at DESC",
            (user_id, user_id),
        ).fetchall()
    return [thread_json(row, user_id) for row in rows]


@app.post("/threads")
def open_thread(body: ThreadBody, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    if user_id not in {body.authorId, body.participantId}:
        raise HTTPException(403, "Нельзя открыть чужую переписку")
    thread_id = f"{body.announcementId}::{body.participantId}"
    now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    with db() as connection:
        existing = connection.execute("SELECT * FROM threads WHERE id = ?", (thread_id,)).fetchone()
        if existing is None:
            connection.execute(
                """
                INSERT INTO threads (
                  id, announcement_id, author_id, participant_id, author_name,
                  participant_name, announcement_title, last_message, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, NULL, ?)
                """,
                (
                    thread_id,
                    body.announcementId,
                    body.authorId,
                    body.participantId,
                    body.authorName,
                    body.participantName,
                    body.announcementTitle,
                    now,
                ),
            )
            existing = connection.execute("SELECT * FROM threads WHERE id = ?", (thread_id,)).fetchone()
    return thread_json(existing, user_id)


@app.get("/threads/{thread_id}/messages")
def list_messages(thread_id: str, authorization: str | None = Header(default=None)) -> list:
    user_id = user_id_from(authorization)
    with db() as connection:
        load_thread(connection, thread_id, user_id)
        rows = connection.execute(
            "SELECT * FROM messages WHERE thread_id = ? ORDER BY created_at",
            (thread_id,),
        ).fetchall()
    return [
        {
            "id": row["id"],
            "threadId": row["thread_id"],
            "senderId": row["sender_id"],
            "text": row["text"],
            "imageUrl": row["image_url"],
            "createdAt": row["created_at"],
        }
        for row in rows
    ]


def _message_push(
    connection: sqlite3.Connection,
    thread: sqlite3.Row,
    sender_id: str,
    preview: str,
    is_first: bool,
) -> dict | None:
    recipient_id = thread["participant_id"] if sender_id == thread["author_id"] else thread["author_id"]
    if recipient_id == sender_id:
        return None
    recipient = connection.execute(
        "SELECT fcm_token, notifications_enabled FROM users WHERE id = ?",
        (recipient_id,),
    ).fetchone()
    sender = connection.execute("SELECT name FROM users WHERE id = ?", (sender_id,)).fetchone()
    if recipient is None:
        return None
    sender_name = (sender["name"] if sender else None) or "Пользователь"
    title_text = thread["announcement_title"] or "объявление"
    if is_first and recipient_id == thread["author_id"]:
        title = f"Новый отклик на объявление «{title_text}»"
        body = preview
        kind = "new_response"
    else:
        title = sender_name
        body = f"{title_text}: {preview}"
        kind = "chat_message"
    return {
        "fcm_token": recipient["fcm_token"],
        "enabled": bool(recipient["notifications_enabled"]),
        "recipient_id": recipient_id,
        "title": title,
        "body": body,
        "data": {
            "type": kind,
            "announcementId": thread["announcement_id"],
            "authorId": thread["author_id"],
            "authorName": thread["author_name"] or "Автор",
            "participantId": thread["participant_id"],
            "announcementTitle": title_text,
        },
    }


@app.delete("/threads/{thread_id}/messages/{message_id}")
def delete_message(
    thread_id: str,
    message_id: str,
    authorization: str | None = Header(default=None),
) -> dict:
    user_id = user_id_from(authorization)
    with db() as connection:
        load_thread(connection, thread_id, user_id)
        row = connection.execute(
            "SELECT sender_id FROM messages WHERE id = ? AND thread_id = ?",
            (message_id, thread_id),
        ).fetchone()
        if row is None:
            raise HTTPException(404, "Сообщение не найдено")
        if row["sender_id"] != user_id:
            raise HTTPException(403, "Удалить можно только своё сообщение")
        connection.execute(
            "DELETE FROM messages WHERE id = ? AND thread_id = ?",
            (message_id, thread_id),
        )
        last = connection.execute(
            """
            SELECT text, image_url, created_at FROM messages
            WHERE thread_id = ?
            ORDER BY created_at DESC
            LIMIT 1
            """,
            (thread_id,),
        ).fetchone()
        if last is None:
            connection.execute(
                "UPDATE threads SET last_message = NULL WHERE id = ?",
                (thread_id,),
            )
        else:
            preview = (last["text"] or "").strip() or ("Фото" if last["image_url"] else "")
            connection.execute(
                "UPDATE threads SET last_message = ?, updated_at = ? WHERE id = ?",
                (preview or None, last["created_at"], thread_id),
            )
    return {"ok": True}


@app.post("/threads/{thread_id}/messages")
def send_message(thread_id: str, body: MessageBody, authorization: str | None = Header(default=None)) -> dict:
    user_id = user_id_from(authorization)
    text = (body.text or "").strip()
    image = (body.imageUrl or "").strip()
    if not text and not image:
        raise HTTPException(400, "Пустое сообщение")
    now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    message_id = str(uuid.uuid4())
    push: dict | None = None
    with db() as connection:
        thread = load_thread(connection, thread_id, user_id)
        previous = connection.execute(
            "SELECT COUNT(*) AS total FROM messages WHERE thread_id = ?",
            (thread_id,),
        ).fetchone()
        is_first = int(previous["total"]) == 0
        connection.execute(
            "INSERT INTO messages (id, thread_id, sender_id, text, image_url, created_at) VALUES (?, ?, ?, ?, ?, ?)",
            (message_id, thread_id, user_id, text or None, image or None, now),
        )
        connection.execute(
            "UPDATE threads SET last_message = ?, updated_at = ? WHERE id = ?",
            (text or "Фото", now, thread_id),
        )
        push = _message_push(connection, thread, user_id, text or "Фото", is_first)
    if push is not None:
        send_chat_push(**push)
    return {
        "id": message_id,
        "threadId": thread_id,
        "senderId": user_id,
        "text": text or None,
        "imageUrl": image or None,
        "createdAt": now,
    }
