"""Юнит-тесты нормализации ответа Yandex без сетевых вызовов."""

from __future__ import annotations

import unittest
from unittest import mock

import breed_recognize as br


class BreedRecognizeTest(unittest.TestCase):
    def test_match_catalog_breed(self) -> None:
        self.assertEqual(br._match_breed("Лабрадор", "dog"), ("Лабрадор", "dog"))
        self.assertEqual(br._match_breed("лабрадор", "dog"), ("Лабрадор", "dog"))

    def test_match_mongrel_uses_species(self) -> None:
        self.assertEqual(br._match_breed("Беспородная", "cat"), ("Беспородная", "cat"))

    def test_freeform_russian_breed(self) -> None:
        self.assertEqual(br._match_breed("Шпиц", "dog"), ("Шпиц", "dog"))

    def test_confidence_percent(self) -> None:
        self.assertAlmostEqual(br._confidence(80), 0.8)
        self.assertAlmostEqual(br._confidence(0.55), 0.55)

    def test_extract_fenced_json(self) -> None:
        payload = br._extract_json(
            'Вот ответ:\n```json\n{"breed":"Мопс","species":"dog","confidence":0.9}\n```'
        )
        self.assertEqual(payload["breed"], "Мопс")

    def test_recognize_parses_yandex_payload(self) -> None:
        fake = {
            "choices": [
                {
                    "message": {
                        "content": '{"breed":"Сибирский хаски","species":"dog","confidence":0.91}',
                    }
                }
            ]
        }
        with mock.patch.object(br, "_call_yandex", return_value=fake):
            result = br.recognize_breed_bytes(b"fake-jpeg-bytes", "image/jpeg")
        self.assertEqual(result["breed"], "Сибирский хаски")
        self.assertEqual(result["species"], "dog")
        self.assertAlmostEqual(result["confidence"], 0.91)


if __name__ == "__main__":
    unittest.main()
