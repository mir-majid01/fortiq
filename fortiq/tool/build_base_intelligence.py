"""Build Fortiq's curated Base Intelligence asset from the packaged catalogue.

Only two kinds of upstream evidence are curated:

* creator-supplied defensive compositions with explicit building counts; and
* FWA Rising Dawn records whose creator description identifies the intended
  Farm War Alliance use.

The generator never infers placement, coverage, weaknesses, vulnerabilities,
or trap/Tesla counts.
"""

from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path
from typing import Any


SCHEMA_VERSION = 1
DATASET_VERSION = "2026-11-27"
AS_OF = "2026-11-27"

ROOT = Path(__file__).resolve().parents[1]
CATALOGUE_PATH = ROOT / "assets" / "data" / "cleared_catalogue.json"
OUTPUT_PATH = ROOT / "assets" / "data" / "base_intelligence.json"

COMPOSITION_PATTERN = re.compile(
    r"\b(\d+)\s*x\s*"
    r"((?:(?:multi|single)\s+)?infernos?(?:\s+towers?)?|"
    r"(?:poison|rage|wizard|archer|cannon)\s+towers?|"
    r"multi\s+bows?|ground\s+bows?|air\s+bows?|"
    r"air\s+defenses?|cannon|mortars?|traps?|teslas?)",
    re.IGNORECASE,
)

BUILDING_FUNCTIONS = {
    "Multi Inferno": "single-target splash damage with a rage bonus",
    "Single Inferno": "single-target damage over time with a rage bonus",
    "Poison Tower": "damage over time that ignores hit points",
    "Rage Tower": "ground damage over time in a radius around the tower",
    "Ground Bow": "medium-range ground defence",
    "Multi Bow": "long-range defence against ground and air troops",
    "Air Bow": "long-range defence against air troops",
    "Wizard Tower": "splash damage against ground and air troops",
    "Archer Tower": "long-range defence against ground and air troops",
    "Cannon Tower": "ground-only defence with splash damage",
    "Air Defense": "dedicated anti-air defence",
    "Cannon": "ground-only defence with splash damage",
    "Mortar": "long-range splash damage against ground troops",
    "Trap": "hidden damage or slow effect when enemy units trigger it",
    "Tesla": "chain-lightning defence against ground troops",
}


def canonical_building(value: str) -> str | None:
    """Return a stable building name for an explicitly counted building."""
    normalized = " ".join(value.strip().lower().split())
    if normalized.startswith("multi inferno"):
        return "Multi Inferno"
    if normalized.startswith("single inferno"):
        return "Single Inferno"
    if normalized.startswith("poison tower"):
        return "Poison Tower"
    if normalized.startswith("rage tower"):
        return "Rage Tower"
    if normalized.startswith("wizard tower"):
        return "Wizard Tower"
    if normalized.startswith("archer tower"):
        return "Archer Tower"
    if normalized.startswith("cannon tower"):
        return "Cannon Tower"
    if normalized.startswith("multi bow"):
        return "Multi Bow"
    if normalized.startswith("ground bow"):
        return "Ground Bow"
    if normalized.startswith("air bow"):
        return "Air Bow"
    if normalized.startswith("air defense"):
        return "Air Defense"
    if normalized == "cannon":
        return "Cannon"
    if normalized == "mortar":
        return "Mortar"
    if normalized == "trap":
        return "Trap"
    if normalized == "tesla":
        return "Tesla"
    return None


def parse_composition(description: str) -> list[tuple[int, str]]:
    """Extract only explicit count-and-building pairs from a description."""
    items: list[tuple[int, str]] = []
    for match in COMPOSITION_PATTERN.finditer(description):
        count = int(match.group(1))
        building = canonical_building(match.group(2))
        if building is not None:
            items.append((count, building))
    return items


def building_phrase(count: int, building: str) -> str:
    """Format one counted building without adding an interpretation."""
    if building == "Multi Inferno":
        return "Multi Inferno tower" if count == 1 else "Multi Inferno towers"
    if building == "Single Inferno":
        return "Single Inferno tower" if count == 1 else "Single Inferno towers"
    if count == 1:
        return building
    if building == "Air Defense":
        return "Air Defenses"
    return f"{building}s"


def join_with_and(parts: list[str]) -> str:
    """Join a list of phrases in source order."""
    if len(parts) == 1:
        return parts[0]
    if len(parts) == 2:
        return f"{parts[0]} and {parts[1]}"
    return f"{', '.join(parts[:-1])} and {parts[-1]}"


def composition_entry(record: dict[str, Any]) -> dict[str, Any]:
    """Create a reviewed entry that restates one creator composition."""
    description = str(record.get("description") or "")
    items = parse_composition(description)
    if not items:
        raise ValueError(f"No defensive composition found for {record['id']}")

    creator = str(record.get("builder") or "").strip()
    if not creator:
        raise ValueError(f"Composition record has no creator: {record['id']}")

    composition = join_with_and(
        [f"{count} {building_phrase(count, building)}" for count, building in items]
    )
    unique_buildings = list(dict.fromkeys(building for _, building in items))
    strengths = [
        f"{building} — {BUILDING_FUNCTIONS[building]}"
        for building in unique_buildings
    ]

    return {
        "baseId": record["id"],
        "layoutArchetype": None,
        "defensiveStrategy": None,
        "townHallPlacement": None,
        "defensivePositioning": None,
        "compartmentPathing": None,
        "intendedUse": [],
        "defensivePriorities": [],
        "resistedAttackStrategies": [],
        "strengths": strengths,
        "weaknesses": [],
        "vulnerabilities": [],
        "placementConsiderations": [],
        "designExplanation": f"The creator lists {composition}.",
        "verificationStatus": "Fortiq reviewed",
        "sourceRefs": [f"creator: {creator}"],
    }


def fwa_entry(record: dict[str, Any]) -> dict[str, Any]:
    """Create a reviewed entry for one explicitly identified FWA layout."""
    description = str(record.get("description") or "")
    normalized_description = description.lower()
    if "farm war alliance" not in normalized_description or (
        "rising dawn" not in normalized_description
    ):
        raise ValueError(f"FWA record has an unexpected description: {record['id']}")

    creator = str(record.get("builder") or "").strip()
    if not creator:
        raise ValueError(f"FWA record has no creator: {record['id']}")

    town_hall = record["town_hall"]
    return {
        "baseId": record["id"],
        "layoutArchetype": None,
        "defensiveStrategy": None,
        "townHallPlacement": None,
        "defensivePositioning": None,
        "compartmentPathing": None,
        "intendedUse": ["War", "Farming"],
        "defensivePriorities": [],
        "resistedAttackStrategies": [],
        "strengths": [],
        "weaknesses": [],
        "vulnerabilities": [],
        "placementConsiderations": [],
        "designExplanation": (
            "The creator identifies this as a Farm War Alliance Rising Dawn "
            f"layout for Town Hall {town_hall}."
        ),
        "verificationStatus": "Fortiq reviewed",
        "sourceRefs": [f"creator: {creator}"],
    }


def build_entries(records: list[dict[str, Any]]) -> tuple[list[dict[str, Any]], Counter[str]]:
    """Build all and only evidence-backed curated entries."""
    entries: list[dict[str, Any]] = []
    kinds: Counter[str] = Counter()

    for record in records:
        if record.get("source_id") != "clash-bases":
            continue
        description = str(record.get("description") or "")
        tags = {str(tag).strip().lower() for tag in record.get("tags") or []}
        if parse_composition(description):
            entries.append(composition_entry(record))
            kinds["creator defensive composition"] += 1
        elif tags.intersection({"fwa", "fwa-rising-dawn"}):
            entries.append(fwa_entry(record))
            kinds["FWA series"] += 1

    entries.sort(key=lambda entry: entry["baseId"])
    return entries, kinds


def main() -> None:
    """Generate the curated intelligence asset and print a review summary."""
    with CATALOGUE_PATH.open(encoding="utf-8") as source_file:
        catalogue = json.load(source_file)

    if catalogue.get("schemaVersion") != 1:
        raise ValueError("Unsupported catalogue schema version")
    records = catalogue.get("bases")
    if not isinstance(records, list):
        raise ValueError("Catalogue asset has no bases list")

    entries, kinds = build_entries(records)
    output = {
        "schemaVersion": SCHEMA_VERSION,
        "datasetVersion": DATASET_VERSION,
        "asOf": AS_OF,
        "entries": entries,
    }

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT_PATH.open("w", encoding="utf-8", newline="\n") as output_file:
        json.dump(output, output_file, ensure_ascii=False, indent=2)
        output_file.write("\n")

    verification_counts = Counter(
        entry.get("verificationStatus") or "Unavailable" for entry in entries
    )
    print(f"Curated entries: {len(entries)}")
    print("By verification status:")
    for status in sorted(verification_counts):
        print(f"  {status}: {verification_counts[status]}")
    print("By evidence kind:")
    for kind in sorted(kinds):
        print(f"  {kind}: {kinds[kind]}")


if __name__ == "__main__":
    main()
