"""Build Fortiq's packaged Clan Castle dataset.

Every number in the generated asset comes from one of three places:

* the verified Clan Castle housing-space capacity per Town Hall;
* a published community guide, recorded with its author, revision and date; or
* an explicit Fortiq inference, which is labelled as such and never presented
  as a published recommendation.

The generator computes every housing-space total from the troop roster, so a
composition can never claim a total the roster does not support, and refuses to
write a composition whose total exceeds the capacity for its Town Hall.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any


SCHEMA_VERSION = 1
DATASET_VERSION = "2026-12-03"
AS_OF = "2026-12-03"

ROOT = Path(__file__).resolve().parents[1]
OUTPUT_PATH = ROOT / "assets" / "data" / "clan_castle_defence.json"

# The verified Clan Castle housing-space capacity per Town Hall, with the
# Clan Castle level published for that Town Hall.
#
# The Clan Castle level is the level the Town Hall *unlocks*, not the level one
# above it. The wiki's Clan Castle statistics table lists the Town Hall level
# required for each Clan Castle level, so Town Hall 5 still has a level 2
# Clan Castle, Town Hall 7 still has a level 3 Clan Castle, and Town Hall 18
# still has a level 14 Clan Castle. Reading the level off the Town Hall
# instead of the table shifts most rows by one or two levels.
#
# Read from the page's permanent revision 626623 (2026-11-19), whose
# "Town Hall Level Required" column was cross-checked against the page text:
# a level 11 Clan Castle is the one available at Town Hall 15, and a level 13
# Clan Castle is the one available at Town Hall 17.
CAPACITIES: list[tuple[int, int, int]] = [
    (1, 0, 0),
    (2, 1, 10),
    (3, 1, 10),
    (4, 2, 15),
    (5, 2, 15),
    (6, 3, 20),
    (7, 3, 20),
    (8, 4, 25),
    (9, 5, 30),
    (10, 6, 35),
    (11, 7, 35),
    (12, 8, 40),
    (13, 9, 45),
    (14, 10, 45),
    (15, 11, 50),
    (16, 12, 50),
    (17, 13, 55),
    (18, 14, 55),
    (19, 15, 60),
]

# id, game data id, display name, housing space, eligibility, note
TROOPS: list[tuple[str, int, str, int | None, str, str]] = [
    ("barbarian", 1000000, "Barbarian", 1, "eligible", ""),
    ("archer", 1000001, "Archer", 1, "eligible", ""),
    ("giant", 1000002, "Giant", 5, "eligible", ""),
    ("goblin", 1000003, "Goblin", 1, "eligible", ""),
    ("wall-breaker", 1000004, "Wall Breaker", 2, "eligible", ""),
    ("balloon", 1000005, "Balloon", 5, "eligible", ""),
    ("wizard", 1000006, "Wizard", 4, "eligible", ""),
    ("healer", 1000007, "Healer", 14, "eligible", ""),
    ("dragon", 1000008, "Dragon", 20, "eligible", ""),
    ("pekka", 1000009, "P.E.K.K.A", 25, "eligible", ""),
    ("baby-dragon", 1000010, "Baby Dragon", 10, "eligible", ""),
    ("miner", 1000011, "Miner", 6, "eligible", ""),
    ("electro-dragon", 1000012, "Electro Dragon", 30, "eligible", ""),
    ("yeti", 1000013, "Yeti", 18, "eligible", ""),
    ("minion", 0, "Minion", 2, "eligible", ""),
    ("hog-rider", 0, "Hog Rider", 5, "eligible", ""),
    ("valkyrie", 0, "Valkyrie", 8, "eligible", ""),
    ("golem", 0, "Golem", 30, "eligible", ""),
    ("witch", 0, "Witch", 12, "eligible", ""),
    ("lava-hound", 0, "Lava Hound", 30, "eligible", ""),
    ("bowler", 0, "Bowler", 6, "eligible", ""),
    ("ice-golem", 0, "Ice Golem", 15, "eligible", ""),
    ("ice-hound", 0, "Ice Hound", 40, "eligible", ""),
    ("dragon-rider", 0, "Dragon Rider", 25, "eligible", ""),
    ("electro-titan", 0, "Electro Titan", 32, "eligible", ""),
    ("root-rider", 0, "Root Rider", 20, "eligible", ""),
    ("druid", 0, "Druid", 16, "eligible", ""),
    ("thrower", 0, "Thrower", 16, "eligible", ""),
    ("apprentice-warden", 0, "Apprentice Warden", 20, "eligible", ""),
    ("furnace", 0, "Furnace", 18, "eligible", ""),
    ("meteor-golem", 0, "Meteor Golem", 40, "eligible", ""),
    ("headhunter", 0, "Headhunter", 6, "eligible", ""),
    (
        "ruin-witch",
        0,
        "Ruin Witch",
        26,
        "limited",
        "It fits a level 13 or higher Clan Castle, but the Clash of Clans "
        "Wiki advises against using it there: while defending it deals very "
        "low damage and can target only one unit at a time.",
    ),
    ("super-barbarian", 0, "Super Barbarian", 5, "eligible", ""),
    ("sneaky-goblin", 0, "Sneaky Goblin", 3, "eligible", ""),
    ("super-archer", 0, "Super Archer", 12, "eligible", ""),
    ("super-giant", 0, "Super Giant", 10, "eligible", ""),
    ("super-wizard", 0, "Super Wizard", 10, "eligible", ""),
    ("super-wall-breaker", 0, "Super Wall Breaker", 8, "eligible", ""),
    ("rocket-balloon", 0, "Rocket Balloon", 8, "eligible", ""),
    ("super-valkyrie", 0, "Super Valkyrie", 20, "eligible", ""),
    ("super-minion", 0, "Super Minion", 12, "eligible", ""),
    ("super-hog-rider", 0, "Super Hog Rider", 12, "eligible", ""),
    ("inferno-dragon", 0, "Inferno Dragon", 15, "eligible", ""),
    ("super-miner", 0, "Super Miner", 24, "eligible", ""),
    ("super-bowler", 0, "Super Bowler", 30, "eligible", ""),
    ("super-yeti", 0, "Super Yeti", 35, "eligible", ""),
    ("super-dragon", 0, "Super Dragon", 40, "eligible", ""),
    ("super-witch", 0, "Super Witch", 40, "eligible", ""),
]

# Heroes occupy a Hero Banner rather than a housing space.
HEROES: list[tuple[str, int, str]] = [
    ("barbarian-king", 28000000, "Barbarian King"),
    ("archer-queen", 28000001, "Archer Queen"),
    ("grand-warden", 28000002, "Grand Warden"),
    ("royal-champion", 28000004, "Royal Champion"),
    ("minion-prince", 28000006, "Minion Prince"),
    ("dragon-duke", 28000007, "Dragon Duke"),
]

SOURCES: list[dict[str, Any]] = [
    {
        "id": "clashofclans-wiki-clan-castle",
        "name": "Clash of Clans Wiki — Clan Castle",
        "url": "https://clashofclans.fandom.com/wiki/Clan_Castle",
        "revision": "626623",
        "timestamp": "2026-11-19",
        "authority": "community wiki",
        "license": "Community wiki text — attribution required",
        "note": (
            "Clan Castle level and housing-space capacity per Town Hall, plus "
            "the deployment order, Guard and Sleep mode, and the housing-space "
            "cost of every troop that can be housed. Fortiq stores the "
            "factual figures only."
        ),
    },
    {
        "id": "clashofclans-wiki-guide-winter1203",
        "name": "Clash of Clans Wiki — Clan Castle Guide: Winter1203",
        "url": "https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/Winter1203",
        "revision": "587940",
        "timestamp": "2022-05-03",
        "authority": "community guide",
        "license": "Community wiki text — attribution required",
        "note": (
            "Clan Castle troop compositions for Town Hall 3 to 6. Fortiq "
            "stores the troop counts only and writes its own suitability notes."
        ),
    },
    {
        "id": "clashofclans-wiki-guide-vexmania",
        "name": "Clash of Clans Wiki — Clan Castle Guide: VexMania",
        "url": "https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/VexMania",
        "revision": "557934",
        "timestamp": "2020-09-10",
        "authority": "community guide",
        "license": "Community wiki text — attribution required",
        "note": (
            "Clan Castle troop compositions for Town Hall 6 to 13. Fortiq "
            "stores the troop counts only and writes its own suitability notes."
        ),
    },
    {
        "id": "clashofclans-wiki-guide-micah-martins-4july",
        "name": "Clash of Clans Wiki — Clan Castle Guide: Micah Martins (4 July)",
        "url": (
            "https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/"
            "Micah_Martins_4_July"
        ),
        "revision": "588370",
        "timestamp": "2022-05-09",
        "authority": "community guide",
        "license": "Community wiki text — attribution required",
        "note": (
            "Clan Castle troop compositions for Town Hall 8 to 13. Fortiq "
            "stores the troop counts only and writes its own suitability notes."
        ),
    },
    {
        "id": "clashofclans-wiki-hero-hall",
        "name": "Clash of Clans Wiki — Hero Hall",
        "url": "https://clashofclans.fandom.com/wiki/Hero_Hall",
        "revision": "626892",
        "timestamp": "2026-11-27",
        "authority": "community wiki",
        "license": "Community wiki text — attribution required",
        "note": (
            "Hero slots and Hero Banners: the Hero Hall grants one Hero Slot "
            "at Town Hall 4 and one more at Town Halls 9, 11 and 13, so a "
            "village can hold four Hero Slots. When defending, a Hero Slot "
            "takes the form of a Hero Banner, and no Hero Banner exists before "
            "Town Hall 7. A Hero occupies a Hero Banner rather than housing "
            "space."
        ),
    },
]

# id, title, purpose, town hall, units, source, verification, explanation
COMPOSITIONS: list[dict[str, Any]] = [
    {
        "id": "winter1203-th3-balloons",
        "title": "Anti-Air Defence",
        "purpose": "A small Clan Castle that answers air troops first.",
        "townHall": 3,
        "units": [("balloon", 2)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "Balloons ignore ground defences and only have to survive air "
            "defences, which makes them the cheapest way to fill a small "
            "Clan Castle."
        ),
    },
    {
        "id": "winter1203-th3-baby-dragon",
        "title": "Standard Defence",
        "purpose": "A single-tank Clan Castle for an early Town Hall.",
        "townHall": 3,
        "units": [("baby-dragon", 1)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "A Baby Dragon fills the whole Clan Castle at Town Hall 3 and "
            "hits both ground and air targets."
        ),
    },
    {
        "id": "winter1203-th4-balloons",
        "title": "Anti-Air Defence",
        "purpose": "A small Clan Castle that answers air troops first.",
        "townHall": 4,
        "units": [("balloon", 2)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "The published pair fills ten of the fifteen available housing "
            "spaces, so the remaining five are left empty on purpose."
        ),
    },
    {
        "id": "winter1203-th4-baby-dragon",
        "title": "Standard Defence",
        "purpose": "A single-tank Clan Castle for an early Town Hall.",
        "townHall": 4,
        "units": [("baby-dragon", 1)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "The published single Baby Dragon fills ten of the fifteen "
            "available housing spaces."
        ),
    },
    {
        "id": "winter1203-th5-ice-golem",
        "title": "Anti-Ground Defence",
        "purpose": "A Clan Castle built around one very tough ground tank.",
        "townHall": 5,
        "units": [("ice-golem", 1)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "An Ice Golem absorbs a great deal of damage before it dies, "
            "which buys time for the rest of the Clan Castle."
        ),
    },
    {
        "id": "winter1203-th5-hog-riders",
        "title": "War Defence",
        "purpose": "A fast Clan Castle that reaches the Town Hall quickly.",
        "townHall": 5,
        "units": [("hog-rider", 3)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "Hog Riders jump straight to the Town Hall and ignore walls, so "
            "three of them fill a Town Hall 5 Clan Castle exactly."
        ),
    },
    {
        "id": "winter1203-th6-dragon",
        "title": "Anti-Air Defence",
        "purpose": "A Clan Castle that answers air troops first.",
        "townHall": 6,
        "units": [("dragon", 1)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "A Dragon fills the whole Town Hall 6 Clan Castle and its splash "
            "damage punishes grouped air troops."
        ),
    },
    {
        "id": "winter1203-th6-wizards-archers",
        "title": "Alternative Composition",
        "purpose": "A spread-out Clan Castle made of cheap ranged troops.",
        "townHall": 6,
        "units": [("wizard", 3), ("archer", 3)],
        "source": "clashofclans-wiki-guide-winter1203",
        "verification": "source-published",
        "explanation": (
            "The published composition uses fifteen of the twenty available "
            "housing spaces. Fortiq keeps it exactly as written rather than "
            "filling the remaining five."
        ),
    },
    {
        "id": "vexmania-th6-dragon",
        "title": "Anti-Air Defence",
        "purpose": "A Clan Castle that answers air troops first.",
        "townHall": 6,
        "units": [("dragon", 1)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "A Dragon fills the whole Town Hall 6 Clan Castle and its splash "
            "damage punishes grouped air troops."
        ),
    },
    {
        "id": "vexmania-th6-balloons",
        "title": "Alternative Composition",
        "purpose": "Four air units that fill the Clan Castle exactly.",
        "townHall": 6,
        "units": [("balloon", 4)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "Four Balloons use the whole Town Hall 6 Clan Castle and keep the "
            "clan castle cheap to keep alive."
        ),
    },
    {
        "id": "vexmania-th7-dragon",
        "title": "Anti-Air Defence",
        "purpose": "A Clan Castle that answers air troops first.",
        "townHall": 7,
        "units": [("dragon", 1)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "A single Dragon is the published choice for a Town Hall 7 Clan "
            "Castle."
        ),
    },
    {
        "id": "vexmania-th7-balloons",
        "title": "Alternative Composition",
        "purpose": "Four air units that fill the Clan Castle exactly.",
        "townHall": 7,
        "units": [("balloon", 4)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "Four Balloons use the whole Town Hall 7 Clan Castle."
        ),
    },
    {
        "id": "vexmania-th13-dragon-balloons",
        "title": "War Defence",
        "purpose": "A heavy Town Hall 13 Clan Castle for war attacks.",
        "townHall": 13,
        "units": [("dragon", 1), ("balloon", 5)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "One Dragon anchors the Clan Castle while five Balloons cover the "
            "air troops that get through."
        ),
    },
    {
        "id": "vexmania-th13-two-dragons-balloon",
        "title": "Anti-Air Defence",
        "purpose": "A Town Hall 13 Clan Castle built around two Dragons.",
        "townHall": 13,
        "units": [("dragon", 2), ("balloon", 1)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "Two Dragons give the Clan Castle the strongest single-target "
            "damage available at Town Hall 13."
        ),
    },
    {
        "id": "vexmania-th13-dragon-balloons-headhunter-minions",
        "title": "Alternative Composition",
        "purpose": "A mixed Town Hall 13 Clan Castle with a different balance.",
        "townHall": 13,
        "units": [
            ("dragon", 1),
            ("balloon", 3),
            ("headhunter", 1),
            ("minion", 2),
        ],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "The Headhunter reaches the unprotected side of the base while "
            "the Dragon and the Balloons hold the centre."
        ),
    },
    {
        "id": "vexmania-th13-lava-hound-balloons",
        "title": "Anti-Ground Defence",
        "purpose": "A tank-heavy Town Hall 13 Clan Castle.",
        "townHall": 13,
        "units": [("lava-hound", 1), ("balloon", 3)],
        "source": "clashofclans-wiki-guide-vexmania",
        "verification": "source-published",
        "explanation": (
            "The Lava Hound soaks damage while the Balloons destroy the "
            "support troops behind it."
        ),
    },
    {
        "id": "micah-martins-th8-dragon-balloon",
        "title": "War Defence",
        "purpose": "A Town Hall 8 Clan Castle for war attacks.",
        "townHall": 8,
        "units": [("dragon", 1), ("balloon", 1)],
        "source": "clashofclans-wiki-guide-micah-martins-4july",
        "verification": "source-published",
        "explanation": (
            "A Dragon and a Balloon split the Clan Castle between heavy "
            "single-target damage and splash damage."
        ),
    },
    {
        "id": "micah-martins-th8-baby-dragon-witch-archers",
        "title": "Standard Defence",
        "purpose": "A Town Hall 8 Clan Castle that spreads its damage.",
        "townHall": 8,
        "units": [("baby-dragon", 1), ("witch", 1), ("archer", 3)],
        "source": "clashofclans-wiki-guide-micah-martins-4july",
        "verification": "source-published",
        "explanation": (
            "The Witch splashes over several troops at once while the Archers "
            "keep shooting from behind."
        ),
    },
    {
        "id": "micah-martins-th13-baby-dragon-ice-golem-witch-valkyrie",
        "title": "Anti-Ground Defence",
        "purpose": "A durable Town Hall 13 Clan Castle against ground troops.",
        "townHall": 13,
        "units": [
            ("baby-dragon", 1),
            ("ice-golem", 1),
            ("witch", 1),
            ("valkyrie", 1),
        ],
        "source": "clashofclans-wiki-guide-micah-martins-4july",
        "verification": "source-published",
        "explanation": (
            "The Ice Golem and the Valkyrie hold the line while the Baby "
            "Dragon and the Witch work through the middle of the base."
        ),
    },
    {
        "id": "micah-martins-th13-archers",
        "title": "Alternative Composition",
        "purpose": "A Town Hall 13 Clan Castle made entirely of Archers.",
        "townHall": 13,
        "units": [("archer", 45)],
        "source": "clashofclans-wiki-guide-micah-martins-4july",
        "verification": "source-published",
        "explanation": (
            "Forty-five Archers fill the Clan Castle exactly. Cheap troops "
            "survive longer against splash damage than a single big tank."
        ),
    },
    {
        "id": "fortiq-th15-electro-titan-inferno-dragon-archers",
        "title": "War Defence",
        "purpose": "A Town Hall 15 Clan Castle built around an Electro Titan.",
        "townHall": 15,
        "units": [
            ("electro-titan", 1),
            ("inferno-dragon", 1),
            ("archer", 3),
        ],
        "source": "clashofclans-wiki-clan-castle",
        "verification": "fortiq-inferred",
        "explanation": (
            "Fortiq inferred this pairing from the published Clan Castle "
            "capacity and the housing cost of each troop. It is not a "
            "published recommendation."
        ),
    },
    {
        "id": "fortiq-th17-electro-titan-inferno-dragon-headhunter-archers",
        "title": "War Defence",
        "purpose": "A Town Hall 17 Clan Castle built around an Electro Titan.",
        "townHall": 17,
        "units": [
            ("electro-titan", 1),
            ("inferno-dragon", 1),
            ("headhunter", 1),
            ("archer", 2),
        ],
        "source": "clashofclans-wiki-clan-castle",
        "verification": "fortiq-inferred",
        "explanation": (
            "Fortiq inferred this pairing from the published Clan Castle "
            "capacity and the housing cost of each troop. It is not a "
            "published recommendation."
        ),
    },
]


def build_troops() -> list[dict[str, Any]]:
    troops: list[dict[str, Any]] = []
    for troop_id, data_id, name, housing, eligibility, note in TROOPS:
        record: dict[str, Any] = {
            "id": troop_id,
            "dataId": data_id,
            "name": name,
            "kind": "troop",
            "housingSpace": housing,
            "eligibility": eligibility,
            "eligibilityNote": note,
            "includeInRoster": True,
            "sourceRefs": ["clashofclans-wiki-clan-castle"],
        }
        if data_id == 0:
            record["dataIdNote"] = (
                "The game data identifier was not independently verified, so "
                "Fortiq does not record one."
            )
        troops.append(record)

    for troop_id, data_id, name in HEROES:
        troops.append(
            {
                "id": troop_id,
                "dataId": data_id,
                "name": name,
                "kind": "hero",
                "housingSpace": None,
                "eligibility": "heroBanner",
                "eligibilityNote": (
                    "Heroes use a Hero Banner and occupy no housing space. A "
                    "Clan Castle holds up to four Hero Banners."
                ),
                "includeInRoster": False,
                "sourceRefs": ["clashofclans-wiki-hero-hall"],
            }
        )
    return troops


def build_compositions(
    troops: list[dict[str, Any]],
    capacities: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    housing = {troop["id"]: troop["housingSpace"] for troop in troops}
    capacity_by_hall = {entry["townHall"]: entry for entry in capacities}

    compositions: list[dict[str, Any]] = []
    for entry in COMPOSITIONS:
        units = [{"troopId": troop_id, "quantity": quantity}
                 for troop_id, quantity in entry["units"]]
        total = sum(
            quantity * housing[troop_id] for troop_id, quantity in entry["units"]
        )
        capacity = capacity_by_hall[entry["townHall"]]["housingCapacity"]
        if total > capacity:
            raise ValueError(
                f"{entry['id']} uses {total} housing spaces but Town Hall "
                f"{entry['townHall']} only holds {capacity}"
            )
        inferred = entry["verification"] == "fortiq-inferred"
        compositions.append(
            {
                "id": entry["id"],
                "title": entry["title"],
                "purpose": entry["purpose"],
                "townHall": entry["townHall"],
                "units": units,
                "totalHousingSpace": total,
                "capacityHousingSpace": capacity,
                "quantityStatus": "inferred" if inferred else "published",
                "totalStatus": "exact" if total == capacity
                else "underfills-capacity",
                "verificationStatus": entry["verification"],
                "gameVersion": None,
                "explanation": entry["explanation"],
                "spellRecommendation": None,
                "siegeMachine": None,
                "sourceRefs": [entry["source"]],
            }
        )
    return compositions


def main() -> None:
    """Generate the packaged dataset and print a review summary."""
    capacities = [
        {
            "townHall": town_hall,
            "clanCastleLevel": level,
            "housingCapacity": housing_capacity,
            "evidenceStatus": "verified",
            "sourceRefs": ["clashofclans-wiki-clan-castle"],
        }
        for town_hall, level, housing_capacity in CAPACITIES
    ]
    troops = build_troops()
    compositions = build_compositions(troops, capacities)

    dataset = {
        "schemaVersion": SCHEMA_VERSION,
        "datasetVersion": DATASET_VERSION,
        "asOf": AS_OF,
        "gameVersion": None,
        "sources": SOURCES,
        "capacities": capacities,
        "troops": troops,
        "compositions": compositions,
    }

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT_PATH.open("w", encoding="utf-8", newline="\n") as output_file:
        json.dump(dataset, output_file, ensure_ascii=False, indent=2)
        output_file.write("\n")

    print(f"Troops: {len(troops)}")
    print(f"Capacities: {len(capacities)}")
    print(f"Compositions: {len(compositions)}")
    by_hall: dict[int, int] = {}
    for composition in compositions:
        by_hall[composition["townHall"]] = by_hall.get(
            composition["townHall"], 0
        ) + 1
    print("Compositions by Town Hall:")
    for town_hall in sorted(by_hall):
        print(f"  TH{town_hall}: {by_hall[town_hall]}")
    published = sum(
        1
        for composition in compositions
        if composition["verificationStatus"] == "source-published"
    )
    print(f"Source-published: {published}")
    print(f"Fortiq-inferred: {len(compositions) - published}")


if __name__ == "__main__":
    main()
