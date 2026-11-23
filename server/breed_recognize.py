"""Серверный fallback распознавания породы через Yandex Vision LLM.

Тот же контракт, что у ИИ-садовника: chat/completions + data:image;base64.
"""

from __future__ import annotations

import base64
import json
import os
import re
import urllib.error
import urllib.request
from typing import Any

YANDEX_URI = "https://ai.api.cloud.yandex.net/v1/chat/completions"
MAX_IMAGE_BYTES = 3_500_000

# Каталог совпадает с локальным ImageNet→порода маппингом во Flutter.
BREED_CATALOG: list[tuple[str, str]] = [
    ("Чихуахуа", "dog"),
    ("Японский хин", "dog"),
    ("Мальтийская болонка", "dog"),
    ("Пекинес", "dog"),
    ("Ши-тцу", "dog"),
    ("Кавалер-кинг-чарльз-спаниель", "dog"),
    ("Папийон", "dog"),
    ("Той-терьер", "dog"),
    ("Родезийский риджбек", "dog"),
    ("Афганская борзая", "dog"),
    ("Бассет-хаунд", "dog"),
    ("Бигль", "dog"),
    ("Бладхаунд", "dog"),
    ("Блютик-кунхаунд", "dog"),
    ("Чёрно-подпалый кунхаунд", "dog"),
    ("Уокер-хаунд", "dog"),
    ("Английский фоксхаунд", "dog"),
    ("Редбон-кунхаунд", "dog"),
    ("Русская псовая борзая", "dog"),
    ("Ирландский волкодав", "dog"),
    ("Левретка", "dog"),
    ("Уиппет", "dog"),
    ("Ивисская борзая", "dog"),
    ("Норвежский элкхаунд", "dog"),
    ("Оттерхаунд", "dog"),
    ("Салюки", "dog"),
    ("Дирхаунд", "dog"),
    ("Веймаранер", "dog"),
    ("Стаффордширский бультерьер", "dog"),
    ("Американский стаффордширский терьер", "dog"),
    ("Бедлингтон-терьер", "dog"),
    ("Бордер-терьер", "dog"),
    ("Керри-блю-терьер", "dog"),
    ("Ирландский терьер", "dog"),
    ("Норфолк-терьер", "dog"),
    ("Норвич-терьер", "dog"),
    ("Йоркширский терьер", "dog"),
    ("Фокстерьер жесткошёрстный", "dog"),
    ("Лейкленд-терьер", "dog"),
    ("Силихем-терьер", "dog"),
    ("Эрдельтерьер", "dog"),
    ("Керн-терьер", "dog"),
    ("Австралийский терьер", "dog"),
    ("Денди-динмонт-терьер", "dog"),
    ("Бостон-терьер", "dog"),
    ("Цвергшнауцер", "dog"),
    ("Ризеншнауцер", "dog"),
    ("Миттельшнауцер", "dog"),
    ("Скотч-терьер", "dog"),
    ("Тибетский терьер", "dog"),
    ("Сили-терьер", "dog"),
    ("Ирландский мягкошёрстный пшеничный терьер", "dog"),
    ("Вест-хайленд-уайт-терьер", "dog"),
    ("Лхаса апсо", "dog"),
    ("Прямошёрстный ретривер", "dog"),
    ("Курчавошёрстный ретривер", "dog"),
    ("Золотистый ретривер", "dog"),
    ("Лабрадор", "dog"),
    ("Чесапик-бей-ретривер", "dog"),
    ("Курцхаар", "dog"),
    ("Венгерская выжла", "dog"),
    ("Английский сеттер", "dog"),
    ("Ирландский сеттер", "dog"),
    ("Шотландский сеттер", "dog"),
    ("Бретонский эпаньоль", "dog"),
    ("Кламбер-спаниель", "dog"),
    ("Английский спрингер-спаниель", "dog"),
    ("Валлийский спрингер-спаниель", "dog"),
    ("Кокер-спаниель", "dog"),
    ("Суссекс-спаниель", "dog"),
    ("Ирландский водяной спаниель", "dog"),
    ("Кувас", "dog"),
    ("Схипперке", "dog"),
    ("Грюнендаль", "dog"),
    ("Малинуа", "dog"),
    ("Бриар", "dog"),
    ("Австралийский келпи", "dog"),
    ("Комондор", "dog"),
    ("Бобтейл", "dog"),
    ("Шелти", "dog"),
    ("Колли", "dog"),
    ("Бордер-колли", "dog"),
    ("Фландрский бувье", "dog"),
    ("Ротвейлер", "dog"),
    ("Немецкая овчарка", "dog"),
    ("Доберман", "dog"),
    ("Цвергпинчер", "dog"),
    ("Большой швейцарский зенненхунд", "dog"),
    ("Бернский зенненхунд", "dog"),
    ("Аппенцеллер", "dog"),
    ("Энтлебухер", "dog"),
    ("Боксёр", "dog"),
    ("Бульмастиф", "dog"),
    ("Тибетский мастиф", "dog"),
    ("Французский бульдог", "dog"),
    ("Немецкий дог", "dog"),
    ("Сенбернар", "dog"),
    ("Эскимосская лайка", "dog"),
    ("Маламут", "dog"),
    ("Сибирский хаски", "dog"),
    ("Далматин", "dog"),
    ("Аффенпинчер", "dog"),
    ("Басенджи", "dog"),
    ("Мопс", "dog"),
    ("Леонбергер", "dog"),
    ("Ньюфаундленд", "dog"),
    ("Пиренейская горная собака", "dog"),
    ("Самоед", "dog"),
    ("Померанский шпиц", "dog"),
    ("Чау-чау", "dog"),
    ("Кеесхонд", "dog"),
    ("Брабантский гриффон", "dog"),
    ("Вельш-корги пемброк", "dog"),
    ("Вельш-корги кардиган", "dog"),
    ("Той-пудель", "dog"),
    ("Карликовый пудель", "dog"),
    ("Пудель", "dog"),
    ("Ксолоитцкуинтли", "dog"),
    ("Полосатая кошка", "cat"),
    ("Тигровая кошка", "cat"),
    ("Персидская", "cat"),
    ("Сиамская", "cat"),
    ("Египетская мау", "cat"),
    ("Британская короткошёрстная", "cat"),
    ("Мейн-кун", "cat"),
    ("Сфинкс", "cat"),
    ("Русская голубая", "cat"),
    ("Беспородная", "dog"),
]

_BREED_BY_KEY = {name.casefold(): (name, species) for name, species in BREED_CATALOG}


def yandex_configured() -> bool:
    return bool(os.environ.get("YANDEX_API_KEY", "").strip())


def _model_uri() -> str:
    model = (os.environ.get("YANDEX_MODEL") or "deepseek-v4.1-flash").strip()
    if "://" in model:
        return model
    folder = (os.environ.get("YANDEX_FOLDER_ID") or "").strip()
    if folder:
        return f"gpt://{folder}/{model}/latest"
    return model


def _normalize_mime(value: str | None) -> str | None:
    if not value:
        return None
    mime = value.strip().lower()
    if mime == "image/jpg":
        mime = "image/jpeg"
    if mime in {"image/jpeg", "image/png", "image/webp"}:
        return mime
    return None


def _catalog_text() -> str:
    lines = []
    for name, species in BREED_CATALOG:
        kind = "собака" if species == "dog" else "кошка"
        lines.append(f"{name} ({kind})")
    return "\n".join(lines)


def _extract_json(content: str) -> dict[str, Any]:
    text = content.strip()
    fence = re.search(r"```(?:json)?\s*([\s\S]*?)```", text, re.IGNORECASE)
    if fence:
        text = fence.group(1).strip()
    start = text.find("{")
    end = text.rfind("}")
    if start < 0 or end <= start:
        raise ValueError("no json object")
    decoded = json.loads(text[start : end + 1])
    if not isinstance(decoded, dict):
        raise ValueError("json not object")
    return decoded


def _confidence(raw: Any) -> float:
    try:
        value = float(raw)
    except (TypeError, ValueError):
        return 0.0
    if value > 1.0:
        value = value / 100.0
    return max(0.0, min(1.0, value))


def _match_breed(raw_breed: Any, raw_species: Any) -> tuple[str, str] | None:
    if not isinstance(raw_breed, str):
        return None
    breed = raw_breed.strip()
    if not breed:
        return None
    key = breed.casefold()
    if key in _BREED_BY_KEY:
        # Для «Беспородная» берём species из ответа модели, если валиден.
        catalog_name, catalog_species = _BREED_BY_KEY[key]
        species = str(raw_species or "").strip().lower()
        if catalog_name == "Беспородная" and species in {"dog", "cat"}:
            return catalog_name, species
        return catalog_name, catalog_species
    species = str(raw_species or "").strip().lower()
    if species not in {"dog", "cat"}:
        return None
    # Свободная порода от vision-модели — допускаем короткое русское название.
    if 2 <= len(breed) <= 64:
        return breed, species
    return None


def _yandex_body(image_b64: str, mime: str) -> dict[str, Any]:
    return {
        "model": _model_uri(),
        "temperature": 0.1,
        "max_tokens": 400,
        "messages": [
            {
                "role": "system",
                "content": (
                    "Ты помогаешь определить породу собаки или кошки по фото для объявления "
                    "о потерянном или найденном животном в России. "
                    "Ответь только JSON без пояснений:\n"
                    '{"breed":"название породы","species":"dog|cat","confidence":0.0,"summary":"кратко"}\n'
                    "breed предпочтительно из списка ниже. Если помесь или неизвестно — "
                    '"Беспородная". species только dog или cat. '
                    "Если на фото не питомец — breed null, confidence 0. "
                    "Это подсказка, не лабораторный диагноз.\n"
                    "Список пород:\n" + _catalog_text()
                ),
            },
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": "Какая порода у животного на фото?"},
                    {
                        "type": "image_url",
                        "image_url": {"url": f"data:{mime};base64,{image_b64}"},
                    },
                ],
            },
        ],
    }


def _call_yandex(body: dict[str, Any]) -> dict[str, Any]:
    api_key = os.environ.get("YANDEX_API_KEY", "").strip()
    if not api_key:
        raise RuntimeError("YANDEX_API_KEY не задан")
    request = urllib.request.Request(
        YANDEX_URI,
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=45) as response:
            raw = response.read().decode("utf-8")
            status = response.status
    except urllib.error.HTTPError as error:
        payload = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Yandex HTTP {error.code}: {payload[:200]}") from error
    if status < 200 or status >= 300:
        raise RuntimeError(f"Yandex HTTP {status}")
    decoded = json.loads(raw)
    if not isinstance(decoded, dict):
        raise RuntimeError("Некорректный ответ Yandex")
    return decoded


def recognize_breed_bytes(image_bytes: bytes, mime_type: str | None = "image/jpeg") -> dict[str, Any] | None:
    """Возвращает {breed, confidence, species} или None."""
    mime = _normalize_mime(mime_type) or "image/jpeg"
    if not image_bytes or len(image_bytes) > MAX_IMAGE_BYTES:
        raise ValueError("Фото слишком большое или пустое")
    image_b64 = base64.b64encode(image_bytes).decode("ascii")
    reply = _call_yandex(_yandex_body(image_b64, mime))
    try:
        content = reply["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as error:
        raise RuntimeError("Пустой ответ модели") from error
    if not isinstance(content, str):
        raise RuntimeError("Пустой ответ модели")
    payload = _extract_json(content)
    matched = _match_breed(payload.get("breed"), payload.get("species"))
    if matched is None:
        return None
    confidence = _confidence(payload.get("confidence"))
    if confidence < 0.12:
        return None
    breed, species = matched
    return {
        "breed": breed,
        "confidence": confidence,
        "species": species,
    }
