#!/usr/bin/env python3
"""Fills a simulator's Maple Shapes & Colours with demo players and progress, for
screenshots and testing. Replaces any progress already in that simulator.

    python3 scripts/screenshots/seed_demo.py <simulator-udid>

Quit the app first; relaunch it afterwards.
"""
import json
import random
import subprocess
import sys
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

BUNDLE = "com.mapleshapes.app"
COLOURS = ["red", "orange", "yellow", "green", "blue", "purple", "pink", "brown", "black", "white"]
SHAPES = ["circle", "square", "triangle", "rectangle", "star", "heart", "oval", "diamond"]


def main(udid: str) -> None:
    data_dir = subprocess.check_output(
        ["xcrun", "simctl", "get_app_container", udid, BUNDLE, "data"], text=True
    ).strip()
    rng = random.Random(7)
    now = datetime.now(timezone.utc)
    iso = lambda d: d.replace(microsecond=0).isoformat().replace("+00:00", "Z")

    players = [
        {"id": str(uuid.uuid4()).upper(), "name": "Ellie", "animal": "🦊", "createdAt": iso(now - timedelta(days=20))},
        {"id": str(uuid.uuid4()).upper(), "name": "Theo", "animal": "🐸", "createdAt": iso(now - timedelta(days=12))},
    ]
    skill = {"Ellie": 0.85, "Theo": 0.55}
    history, rounds, levels = {}, [], {}
    for p in players:
        known = {}
        for i, item in enumerate([f"colour.{c}" for c in COLOURS] + [f"shape.{s}" for s in SHAPES]):
            if p["name"] == "Theo" and item.startswith("shape.") and i % 3 == 0:
                continue  # some shapes not seen yet
            chance = skill[p["name"]] + rng.uniform(-0.25, 0.15)
            known[item] = [rng.random() < chance for _ in range(rng.randint(2, 5))]
        history[p["id"]] = known
        for day in range(14 if p["name"] == "Ellie" else 6, 0, -1):
            activity = rng.choice(["colours", "shapes", "both"])
            rounds.append({
                "id": str(uuid.uuid4()).upper(),
                "date": iso(now - timedelta(days=day, hours=rng.randint(0, 5))),
                "playerID": p["id"], "activity": activity, "total": 10,
                "stars": max(2, min(10, round(10 * skill[p["name"]] + rng.randint(-2, 2)))),
                "choices": 4 if p["name"] == "Ellie" else 2,
            })
        levels[f"{p['id']}.colours"] = 4 if p["name"] == "Ellie" else 3
        levels[f"{p['id']}.shapes"] = 3 if p["name"] == "Ellie" else 2

    out = Path(data_dir) / "Library/Application Support/progress.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({"players": players, "rounds": rounds, "history": history, "levels": levels}))
    subprocess.run(["xcrun", "simctl", "spawn", udid, "defaults", "write", BUNDLE, "currentPlayer", players[0]["id"]], check=True)
    print(f"Seeded {len(players)} players and {len(rounds)} rounds into {out}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
