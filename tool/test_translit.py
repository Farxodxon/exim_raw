#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""tool/gen_i18n.py da uz_latn -> uz_cyrl translit funksiyasini tekshiradi."""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass
from gen_i18n import flatten, translit

I18N_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "i18n")
OVERRIDES = {}

CASES = [
    ('Buyurtma', 'Буюртма'),
    ('Siryolar', 'Сирёлар'),
    ("Yorug'", 'Ёруғ'),
    ("Qorong'i", 'Қоронғи'),
    ('Yangilash', 'Янгилаш'),
    ("Ma'lumotnomalar", 'Маълумотномалар'),
    ('Yopish', 'Ёпиш'),
    ("Qo'shish", 'Қўшиш'),
    ("O'chirish", 'Ўчириш'),
    ('Saqlash', 'Сақлаш'),
    ('Bekor', 'Бекор'),
    ('Chiqish', 'Чиқиш'),
    ('Hamkorlar', 'Ҳамкорлар'),
    ('Mahsulotlar', 'Маҳсулотлар'),
    ('Bojxona', 'Божхона'),
    ('Ruxsatnomalar', 'Рухсатномалар'),
    ('Kompaniya', 'Компания'),
    ('Tarix', 'Тарих'),
    ('Profil', 'Профил'),
    ('Avto', 'Авто'),
    ('Til', 'Тил'),
]

LATIN = re.compile(r"[A-Za-z]")


def check_no_latin():
    """Har uz_cyrl qiymatida lotin harf qolmasligini tekshiradi.

    Overrides dan kelgan lotin harflar bundan mustasno.
    """
    with open(os.path.join(I18N_DIR, "uz_latn.json"), encoding="utf-8") as f:
        latn = flatten(json.load(f))
    with open(os.path.join(I18N_DIR, "uz_cyrl_overrides.json"), encoding="utf-8") as f:
        overrides = json.load(f)

    failed = []
    skipped = []
    for key, value in latn.items():
        got = translit(value, overrides)
        if not LATIN.search(got):
            continue
        from_override = any(
            src in value and LATIN.search(tgt) for src, tgt in overrides.items()
        )
        if from_override:
            skipped.append(key)
        else:
            failed.append((key, value, got))

    for key, value, got in failed:
        print(f"FAIL: {key}: {value!r} -> {got!r} (lotin harf qoldi)")
    if skipped:
        print(f"Override sabab o'tkazildi: {', '.join(skipped)}")
    if failed:
        return len(failed)
    print(f"OK: {len(latn)} uz_cyrl qiymatida lotin harf yo'q "
          f"(override istisnolari: {len(skipped)}).")
    return 0


def main():
    failed = 0
    for src, expected in CASES:
        got = translit(src, OVERRIDES)
        status = "OK" if got == expected else "FAIL"
        if got != expected:
            failed += 1
        print(f"{status}: {src!r} -> {got!r} (expected {expected!r})")
    print()
    failed += check_no_latin()
    print()
    if failed:
        print(f"{failed} test(lar) muvaffaqiyatsiz.")
        sys.exit(1)
    print(f"Barcha {len(CASES)} translit testi o'tdi.")


if __name__ == "__main__":
    main()
