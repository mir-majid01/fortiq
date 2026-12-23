#!/usr/bin/env python3
import hashlib
import json
import sys
import zipfile
from pathlib import Path

RIGHTS_ENTRY = "assets/flutter_assets/assets/data/catalogue_rights.json"
CATALOGUE_ENTRY = "assets/flutter_assets/assets/data/cleared_catalogue.json"
INTELLIGENCE_ENTRY = "assets/flutter_assets/assets/data/base_intelligence.json"
CLAN_CASTLE_ENTRY = "assets/flutter_assets/assets/data/clan_castle_defence.json"
REQUIRED_ENTRIES = {
    "AndroidManifest.xml",
    "classes.dex",
    "resources.arsc",
    RIGHTS_ENTRY,
    CATALOGUE_ENTRY,
    INTELLIGENCE_ENTRY,
    CLAN_CASTLE_ENTRY,
}
LIB_FLUTTER_SUFFIX = "/libflutter.so"
FORBIDDEN_SUFFIX = "clash_bases_catalog.json"
# Hosts that publish one multi-megabyte original and no smaller rendition.
# Their previews must be requested through the resize proxy, otherwise a grid
# card downloads the full-size asset.
HEAVY_IMAGE_HOSTS = ("raw.githubusercontent.com/", "media.oneclash.com/layout/")
RESIZE_PROXY_HOST = "wsrv.nl"

# The verified Clan Castle level and housing-space capacity per Town Hall,
# read from the Clash of Clans Wiki Clan Castle statistics table (permanent
# revision 626623, 2026-11-19). The level is the one the Town Hall unlocks,
# not the level one above it: Town Hall 5 still has a level 2 Clan Castle and
# Town Hall 18 still has a level 14 Clan Castle.
CLAN_CASTLE_CAPACITIES = {
    1: (0, 0),
    2: (1, 10),
    3: (1, 10),
    4: (2, 15),
    5: (2, 15),
    6: (3, 20),
    7: (3, 20),
    8: (4, 25),
    9: (5, 30),
    10: (6, 35),
    11: (7, 35),
    12: (8, 40),
    13: (9, 45),
    14: (10, 45),
    15: (11, 50),
    16: (12, 50),
    17: (13, 55),
    18: (14, 55),
    19: (15, 60),
}
# Sources whose URLs are known to resolve. A retired blog post that now
# returns 404 must not be shipped as an attribution link.
LIVE_DATASET_SOURCE_URLS = {
    "https://clashofclans.fandom.com/wiki/Clan_Castle",
    "https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/Winter1203",
    "https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/VexMania",
    "https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/Micah_Martins_4_July",
    "https://clashofclans.fandom.com/wiki/Hero_Hall",
}


def fail(message: str) -> None:
    print(f"APK verification failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def load_json(archive: zipfile.ZipFile, name: str) -> dict:
    try:
        return json.loads(archive.read(name))
    except KeyError:
        fail(f"missing packaged asset: {name}")
    except json.JSONDecodeError as error:
        fail(f"invalid JSON in {name}: {error}")


def verify_catalogue(rights: dict, catalogue: dict) -> tuple[int, int]:
    if rights.get("schemaVersion") != 1:
        fail("rights manifest has an unsupported schema version")
    cleared = {
        source.get("id")
        for source in rights.get("sources", [])
        if source.get("contentRedistribution") == "cleared"
        and source.get("previewRedistribution") == "cleared"
    }
    cleared.discard(None)
    if not cleared:
        fail("rights manifest clears zero sources")

    dataset_sources = rights.get("datasetSources")
    if not isinstance(dataset_sources, list) or not dataset_sources:
        fail("rights manifest declares zero dataset sources")
    for index, source in enumerate(dataset_sources):
        if not isinstance(source, dict):
            fail(f"rights manifest dataset source {index} is not an object")
        url = source.get("upstreamUrl")
        if url not in LIVE_DATASET_SOURCE_URLS:
            fail(
                f"rights manifest dataset source {index} points at an "
                f"unverified URL: {url}"
            )

    if catalogue.get("schemaVersion") != 1:
        fail("catalogue has an unsupported schema version")
    bases = catalogue.get("bases")
    if not isinstance(bases, list) or not bases:
        fail("packaged catalogue contains zero bases")

    ids: set[str] = set()
    source_pages = 0
    for index, base in enumerate(bases):
        if not isinstance(base, dict):
            fail(f"catalogue record {index} is not an object")
        if base.get("source_id") not in cleared:
            fail(f"catalogue record {index} belongs to an uncleared source")
        for field in ("id", "link", "image", "name", "thumbnail"):
            if not isinstance(base.get(field), str) or not base[field]:
                fail(f"catalogue record {index} has an invalid {field}")
        if not base["thumbnail"].startswith("https://"):
            fail(f"catalogue record {index} thumbnail is not an HTTPS URL")
        if base["id"] in ids:
            fail(f"duplicate catalogue id: {base['id']}")
        ids.add(base["id"])
        if any(host in base["image"] for host in HEAVY_IMAGE_HOSTS):
            if RESIZE_PROXY_HOST not in base["thumbnail"]:
                fail(
                    f"catalogue record {index} uses a multi-megabyte preview "
                    "without a lightweight rendition"
                )
        # The source page URL is the one place a reader can check a listing
        # whose creator field is empty, so the build must not drop it.
        source_page = base.get("source_url")
        if source_page is not None:
            if not isinstance(source_page, str) or not source_page.startswith(
                "https://"
            ):
                fail(f"catalogue record {index} has an invalid source_url")
            source_pages += 1

    if source_pages == 0:
        fail("packaged catalogue retains no source page URL")

    return len(bases), len(cleared)


def verify_intelligence(intelligence: dict) -> int:
    if intelligence.get("schemaVersion") != 1:
        fail("curated intelligence has an unsupported schema version")
    if not isinstance(intelligence.get("datasetVersion"), str):
        fail("curated intelligence has no datasetVersion")
    entries = intelligence.get("entries")
    if not isinstance(entries, list) or not entries:
        fail("curated intelligence contains zero entries")
    ids: set[str] = set()
    for index, entry in enumerate(entries):
        if not isinstance(entry, dict):
            fail(f"curated intelligence entry {index} is not an object")
        base_id = entry.get("baseId")
        if not isinstance(base_id, str) or not base_id:
            fail(f"curated intelligence entry {index} has no baseId")
        if base_id in ids:
            fail(f"duplicate curated intelligence base id: {base_id}")
        ids.add(base_id)
        if not entry.get("verificationStatus"):
            fail(f"curated intelligence entry {index} has no verificationStatus")
        if not entry.get("designExplanation"):
            fail(f"curated intelligence entry {index} has no designExplanation")
    return len(entries)


def verify_clan_castle(dataset: dict) -> tuple[int, int, int]:
    if dataset.get("schemaVersion") != 1:
        fail("Clan Castle dataset has an unsupported schema version")
    if not isinstance(dataset.get("datasetVersion"), str):
        fail("Clan Castle dataset has no datasetVersion")

    troops = dataset.get("troops")
    if not isinstance(troops, list) or not troops:
        fail("Clan Castle dataset contains zero troops")
    housing: dict[str, int] = {}
    heroes: set[str] = set()
    for index, troop in enumerate(troops):
        if not isinstance(troop, dict):
            fail(f"Clan Castle troop {index} is not an object")
        troop_id = troop.get("id")
        if not isinstance(troop_id, str) or not troop_id:
            fail(f"Clan Castle troop {index} has no id")
        space = troop.get("housingSpace")
        if troop.get("kind") == "hero":
            # A hero occupies a Hero Banner, not housing space, so it must
            # not declare a housing cost and must stay out of the roster.
            if space is not None:
                fail(f"Clan Castle hero {index} declares a housing space")
            if troop.get("includeInRoster"):
                fail(f"Clan Castle hero {index} is included in the roster")
            heroes.add(troop_id)
            continue
        if not isinstance(space, int) or space <= 0:
            fail(f"Clan Castle troop {index} has an invalid housingSpace")
        housing[troop_id] = space

    capacities = dataset.get("capacities")
    if not isinstance(capacities, list) or not capacities:
        fail("Clan Castle dataset contains zero capacities")
    capacity: dict[int, int] = {}
    for index, record in enumerate(capacities):
        if not isinstance(record, dict):
            fail(f"Clan Castle capacity {index} is not an object")
        town_hall = record.get("townHall")
        space = record.get("housingCapacity")
        if not isinstance(town_hall, int) or not isinstance(space, int):
            fail(f"Clan Castle capacity {index} is invalid")
        expected = CLAN_CASTLE_CAPACITIES.get(town_hall)
        if expected is None:
            fail(f"Clan Castle capacity {index} has an unverified Town Hall")
        level = record.get("clanCastleLevel")
        if level != expected[0]:
            fail(
                f"Clan Castle capacity for Town Hall {town_hall} declares level "
                f"{level} instead of the published level {expected[0]}"
            )
        if space != expected[1]:
            fail(
                f"Clan Castle capacity for Town Hall {town_hall} declares "
                f"{space} housing spaces instead of the published {expected[1]}"
            )
        capacity[town_hall] = space

    sources = dataset.get("sources")
    if not isinstance(sources, list) or not sources:
        fail("Clan Castle dataset declares zero sources")
    for index, source in enumerate(sources):
        if not isinstance(source, dict):
            fail(f"Clan Castle source {index} is not an object")
        url = source.get("url")
        if url not in LIVE_DATASET_SOURCE_URLS:
            fail(f"Clan Castle source {index} points at an unverified URL: {url}")

    compositions = dataset.get("compositions")
    if not isinstance(compositions, list) or not compositions:
        fail("Clan Castle dataset contains zero compositions")
    for index, composition in enumerate(compositions):
        if not isinstance(composition, dict):
            fail(f"Clan Castle composition {index} is not an object")
        town_hall = composition.get("townHall")
        units = composition.get("units")
        if not isinstance(town_hall, int) or not isinstance(units, list):
            fail(f"Clan Castle composition {index} is invalid")
        if town_hall not in capacity:
            fail(f"Clan Castle composition {index} has no verified capacity")
        total = 0
        for unit in units:
            if not isinstance(unit, dict):
                fail(f"Clan Castle composition {index} has an invalid unit")
            troop_id = unit.get("troopId")
            quantity = unit.get("quantity")
            if troop_id in heroes:
                fail(f"Clan Castle composition {index} contains a hero")
            if troop_id not in housing:
                fail(f"Clan Castle composition {index} references an unknown troop")
            if not isinstance(quantity, int) or quantity <= 0:
                fail(f"Clan Castle composition {index} has an invalid quantity")
            total += housing[troop_id] * quantity
        if total != composition.get("totalHousingSpace"):
            fail(f"Clan Castle composition {index} has a wrong housing total")
        if total > capacity[town_hall]:
            fail(f"Clan Castle composition {index} exceeds the verified capacity")
    return len(compositions), len(housing), len(heroes)


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: verify_apk.py <apk-path>")
    apk = Path(sys.argv[1])
    if not apk.is_file():
        fail(f"missing APK: {apk}")

    digest = hashlib.sha256()
    with apk.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)

    try:
        with zipfile.ZipFile(apk) as archive:
            bad_entry = archive.testzip()
            if bad_entry is not None:
                fail(f"CRC error in {bad_entry}")
            names = set(archive.namelist())
            missing = sorted(REQUIRED_ENTRIES - names)
            if missing:
                fail(f"missing required entries: {', '.join(missing)}")
            if not any(name.startswith("lib/") and name.endswith(LIB_FLUTTER_SUFFIX) for name in names):
                fail("missing Flutter engine library (lib/<abi>/libflutter.so)")
            rights = load_json(archive, RIGHTS_ENTRY)
            catalogue = load_json(archive, CATALOGUE_ENTRY)
            intelligence = load_json(archive, INTELLIGENCE_ENTRY)
            clan_castle = load_json(archive, CLAN_CASTLE_ENTRY)
    except zipfile.BadZipFile as error:
        fail(str(error))

    forbidden = sorted(name for name in names if name.endswith(FORBIDDEN_SUFFIX))
    if forbidden:
        fail(f"rights-uncleared catalogue packaged: {', '.join(forbidden)}")

    base_count, cleared_count = verify_catalogue(rights, catalogue)
    if base_count < 1000:
        fail(f"packaged catalogue looks incomplete ({base_count} bases)")
    intelligence_count = verify_intelligence(intelligence)
    composition_count, troop_count, hero_count = verify_clan_castle(clan_castle)

    print(f"APK verification passed: {apk}")
    print(f"size={apk.stat().st_size}")
    print(f"sha256={digest.hexdigest()}")
    print(f"catalogue_bases={base_count}")
    print(f"cleared_sources={cleared_count}")
    print(f"curated_intelligence_entries={intelligence_count}")
    print(f"clan_castle_compositions={composition_count}")
    print(f"clan_castle_troops={troop_count}")
    print(f"clan_castle_heroes={hero_count}")
    print("catalogue_thumbnails=verified")
    print("rights_uncleared_catalogue=absent")


if __name__ == "__main__":
    main()
