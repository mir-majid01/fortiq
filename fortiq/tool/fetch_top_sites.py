#!/usr/bin/env python3
"""Fetch net-new verified Clash of Clans base layouts from top community sites.

Collects layouts with official ``link.clashofclans.com`` OpenLayout links and
HTTPS preview + lightweight thumbnail URLs from three robots-allowed sites:

* ``cocbases`` (cocbases.com) — latest Town Hall 19 & 18 entries
* ``clashofclanslayouts`` (clashofclanslayouts.org) — TH19, BH9, BH10 entries
* ``clashofclans-layouts`` (clashofclans-layouts.com) — TH19 entries

Every record retains its ``source_url`` for attribution and is validated later
by ``tool/build_catalogue.py`` against payload TH/BH matching, unique links,
unique images, and HTTPS thumbnails.

Usage (from ``fortiq`` directory)::

    python3 tool/fetch_top_sites.py --existing assets/data/cleared_catalogue.json
"""

from __future__ import annotations

import argparse
import gzip
import html as html_lib
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
)
REQUEST_DELAY = 0.25
OPEN_LAYOUT_RE = re.compile(
    r"https://link\.clashofclans\.com[^\s\"'<>\\)]*action=OpenLayout[^\s\"'<>\\)]*"
)
PAYLOAD_RE = re.compile(r"^TH(\d+):(HV|WB|BB2|BB):[A-Za-z0-9_-]{32}$")
H1_RE = re.compile(r"(?s)<h1[^>]*>(.*?)</h1>")
META_DESC_RE = re.compile(
    r'<meta[^>]+(?:name="description"|property="og:description")[^>]+content="([^"]*)"',
    re.IGNORECASE,
)

TYPE_MAP = (
    ("cwl", "War"),
    ("war", "War"),
    ("farm", "Farm"),
    ("trophy", "Trophy"),
    ("legend", "Trophy"),
    ("ranked", "Trophy"),
    ("defence", "Trophy"),
    ("defense", "Trophy"),
    ("hybrid", "Hybrid"),
    ("progress", "Progress"),
    ("troll", "Fun"),
    ("fun", "Fun"),
)

TAG_MAP = (
    ("anti-3-star", ("anti-3-star", "anti 3 star", "anti 3 stars", "anti-3")),
    ("anti-2-star", ("anti-2-star", "anti 2 star", "anti 2 stars", "anti-2")),
    ("anti-everything", ("anti-everything", "anti everything")),
    ("anti-air", ("anti-air", "anti air", "anti-dragon", "anti dragon")),
    ("anti-ground", ("anti-ground", "anti ground")),
    ("legend league", ("legend league", "legend-league", "legend_league", "legends")),
    ("clan war league", ("cwl", "clan war league")),
    ("ranked", ("ranked",)),
    ("ring", ("ring base", "ring layout")),
    ("box", ("box base", "box layout")),
)


def fetch(url: str, timeout: int = 18) -> bytes:
    req = urllib.request.Request(
        url,
        headers={
            "User-Agent": USER_AGENT,
            "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
            "Accept-Language": "en-US,en;q=0.9",
        },
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        data = resp.read()
        if url.endswith(".gz"):
            data = gzip.decompress(data)
        return data


def clean_text(raw: str) -> str:
    txt = re.sub(r"<[^>]+>", " ", raw)
    txt = html_lib.unescape(txt)
    return re.sub(r"\s+", " ", txt).strip()


def extract_open_layout(page_html: str) -> tuple[str, int, str] | None:
    for raw in OPEN_LAYOUT_RE.findall(page_html):
        candidate = html_lib.unescape(raw).rstrip("'\");,")
        parsed = urllib.parse.urlparse(candidate)
        qs = urllib.parse.parse_qs(parsed.query)
        layout_id = qs.get("id", [None])[0]
        if not layout_id:
            continue
        match = PAYLOAD_RE.match(layout_id)
        if match:
            return candidate, int(match.group(1)), match.group(2)
    return None


def norm_payload_key(link: str) -> str:
    qs = urllib.parse.parse_qs(urllib.parse.urlparse(link).query)
    return (qs.get("id", [""])[0] or "").strip()


def infer_type(text: str, url: str) -> str:
    hay = f"{url} {text}".lower()
    for token, label in TYPE_MAP:
        if re.search(rf"(?<![a-z0-9]){re.escape(token)}(?![a-z0-9])", hay):
            return label
    return "Home Village" if "th" in url.lower() else "Progress"


def infer_tags(text: str, url: str) -> list[str]:
    hay = f" {url} {text} ".lower()
    hay = re.sub(r"[^a-z0-9]+", " ", hay)
    out: list[str] = []
    for tag, needles in TAG_MAP:
        for n in needles:
            norm = re.sub(r"[^a-z0-9]+", " ", n.lower()).strip()
            if f" {norm} " in hay:
                out.append(tag)
                break
    return out


def fetch_cocbases(seen_payloads: set[str], seen_images: set[str]) -> list[dict]:
    urls: list[str] = []
    for sm in (
        "https://cocbases.com/base-sitemap9.xml",
        "https://cocbases.com/base-sitemap8.xml",
    ):
        try:
            xml = fetch(sm).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"[cocbases] sitemap error {sm}: {e}", file=sys.stderr)
            continue
        locs = re.findall(r"<loc>([^<]+)</loc>", xml)
        if sm.endswith("9.xml"):
            picked = [u for u in locs if "town-hall-19" in u or "town-hall-18" in u]
        else:
            picked = [u for u in locs if "town-hall-19" in u]
        urls.extend(picked)
    urls = sorted(set(urls))
    print(f"[cocbases] checking {len(urls)} candidate pages")

    out: list[dict] = []
    img_re = re.compile(
        r'<img[^>]+src="(https://media\.oneclash\.com/optimized/resized-(\d+)-(\d+)w\.webp)"',
        re.IGNORECASE,
    )
    for i, url in enumerate(urls, 1):
        try:
            page = fetch(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [cocbases {i}/{len(urls)}] skip {url}: {e}", file=sys.stderr)
            continue
        parsed_link = extract_open_layout(page)
        if not parsed_link:
            continue
        link, hall, marker = parsed_link
        pkey = norm_payload_key(link)
        if pkey in seen_payloads:
            continue

        img_match = img_re.search(page)
        if not img_match:
            continue
        img_id = img_match.group(2)
        image = f"https://media.oneclash.com/optimized/resized-{img_id}-1600w.webp"
        thumb = f"https://media.oneclash.com/optimized/resized-{img_id}-400w.webp"
        if image in seen_images:
            continue

        h1_m = H1_RE.search(page)
        title = clean_text(h1_m.group(1)) if h1_m else f"TH{hall} Layout"
        desc_m = META_DESC_RE.search(page)
        desc = clean_text(desc_m.group(1)) if desc_m else None
        if desc and "best th" in desc.lower() and "copy links for war" in desc.lower():
            desc = None
        slug_id = url.rstrip("/").split("/")[-1].replace("base-id-", "")
        base_type = infer_type(title, url)
        # Clean generic cocbases h1 like "Town Hall 19 Base -trophy – Layout id: 083nv"
        if re.search(r"layout id:\s*[a-z0-9]+$", title, re.I):
            name = f"TH{hall} {base_type} Base #{slug_id}"
        else:
            name = title[:90]

        seen_payloads.add(pkey)
        seen_images.add(image)
        out.append(
            {
                "id": f"cb-th{hall}-{slug_id}",
                "name": name,
                "town_hall": hall,
                "type": base_type if marker != "BB2" else infer_type(title, url),
                "link": link,
                "description": desc[:280] if desc else None,
                "builder": None,
                "tags": infer_tags(f"{title} {desc or ''}", url),
                "added": None,
                "image": image,
                "thumbnail": thumb,
                "source_id": "cocbases",
                "source_url": url,
            }
        )
        if i % 25 == 0:
            print(f"  [cocbases {i}/{len(urls)}] collected {len(out)}")
        time.sleep(REQUEST_DELAY)
    print(f"[cocbases] collected {len(out)} net-new records")
    return out


def fetch_coclayouts_org(seen_payloads: set[str], seen_images: set[str]) -> list[dict]:
    sm = fetch("https://clashofclanslayouts.org/sitemap-layouts.xml").decode(
        "utf-8", errors="replace"
    )
    locs = re.findall(r"<loc>([^<]+)</loc>", sm)
    wanted = [
        u
        for u in locs
        if any(seg in u for seg in ("/th19/", "/bh10/", "/bh9/", "/bh8/", "/bh7/"))
    ]
    wanted = sorted(set(wanted))
    print(f"[clashofclanslayouts] checking {len(wanted)} candidate pages")

    out: list[dict] = []
    img_re = re.compile(
        r"(https://clashofclanslayouts\.org/storage/photos/[A-Za-z0-9_-]+)\.webp"
    )
    for i, url in enumerate(wanted, 1):
        try:
            page = fetch(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [org {i}/{len(wanted)}] skip {url}: {e}", file=sys.stderr)
            continue
        parsed_link = extract_open_layout(page)
        if not parsed_link:
            continue
        link, hall, marker = parsed_link
        pkey = norm_payload_key(link)
        if pkey in seen_payloads:
            continue

        stems = img_re.findall(page)
        if not stems:
            continue
        stem = stems[0]
        for suffix in ("_large", "_medium_small", "_medium", "_small", "_thumb"):
            if stem.endswith(suffix):
                stem = stem[: -len(suffix)]
                break
        image = f"{stem}.webp"
        thumb = f"{stem}_thumb.webp"
        if image in seen_images:
            continue

        h1_m = H1_RE.search(page)
        title = clean_text(h1_m.group(1)) if h1_m else f"TH{hall} Layout"
        desc_m = META_DESC_RE.search(page)
        desc = clean_text(desc_m.group(1)) if desc_m else None
        id_m = re.search(r"layout_(\d+)\.html", url)
        lid = id_m.group(1) if id_m else str(i)
        prefix = "bh" if marker in ("BB", "BB2") else "th"
        base_type = infer_type(f"{title} {desc or ''}", url)

        seen_payloads.add(pkey)
        seen_images.add(image)
        out.append(
            {
                "id": f"cclo-{prefix}{hall}-{lid}",
                "name": title[:90],
                "town_hall": hall,
                "type": base_type,
                "link": link,
                "description": desc[:280] if desc else None,
                "builder": None,
                "tags": infer_tags(f"{title} {desc or ''}", url),
                "added": None,
                "image": image,
                "thumbnail": thumb,
                "source_id": "clashofclanslayouts",
                "source_url": url,
            }
        )
        if i % 25 == 0:
            print(f"  [org {i}/{len(wanted)}] collected {len(out)}")
        time.sleep(REQUEST_DELAY)
    print(f"[clashofclanslayouts] collected {len(out)} net-new records")
    return out


def fetch_coclayouts_com(seen_payloads: set[str], seen_images: set[str]) -> list[dict]:
    sm = fetch("https://clashofclans-layouts.com/sitemaps/bases_en.xml.gz").decode(
        "utf-8", errors="replace"
    )
    locs = re.findall(r"<loc>([^<]+)</loc>", sm)
    wanted = sorted(
        {
            u
            for u in locs
            if "/plans/th_19/" in u and u.endswith(".html")
        }
    )
    print(f"[clashofclans-layouts] checking {len(wanted)} candidate pages")

    out: list[dict] = []
    img_re = re.compile(
        r"(?:https://clashofclans-layouts\.com)?(/pics/th19_plans/[a-z0-9_]+/original/[A-Za-z0-9_.-]+\.jpg)"
    )
    for i, url in enumerate(wanted, 1):
        try:
            page = fetch(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [com {i}/{len(wanted)}] skip {url}: {e}", file=sys.stderr)
            continue
        parsed_link = extract_open_layout(page)
        if not parsed_link:
            continue
        link, hall, _marker = parsed_link
        pkey = norm_payload_key(link)
        if pkey in seen_payloads:
            continue

        img_m = img_re.search(page)
        if not img_m:
            continue
        rel = img_m.group(1)
        image = f"https://clashofclans-layouts.com{rel}"
        thumb = f"https://clashofclans-layouts.com{rel.replace('/original/', '/preview/')}"
        if image in seen_images:
            continue

        h1_m = H1_RE.search(page)
        raw_title = clean_text(h1_m.group(1)) if h1_m else f"TH{hall} Layout"
        # Trim noisy SEO suffix like " - best plan / layout / design - Clash of Clans 2026 - (#19)"
        title = re.sub(
            r"\s*-\s*best plan\s*/\s*layout.*$", "", raw_title, flags=re.I
        ).strip()
        title = re.sub(r"\s*with Link,?\s*", " ", title, flags=re.I).strip()
        title = re.sub(r"\s{2,}", " ", title)
        desc_m = META_DESC_RE.search(page)
        desc = clean_text(desc_m.group(1)) if desc_m else None
        slug = url.rstrip("/").split("/")[-1].replace(".html", "")
        base_type = infer_type(f"{raw_title} {slug}", url)

        seen_payloads.add(pkey)
        seen_images.add(image)
        out.append(
            {
                "id": f"cclc-th{hall}-{slug}",
                "name": f"{title[:80]} (#{slug.split('_')[-1]})"
                if "#" not in title
                else title[:90],
                "town_hall": hall,
                "type": base_type,
                "link": link,
                "description": desc[:280] if desc else None,
                "builder": None,
                "tags": infer_tags(f"{raw_title} {desc or ''}", url),
                "added": None,
                "image": image,
                "thumbnail": thumb,
                "source_id": "clashofclans-layouts",
                "source_url": url,
            }
        )
        if i % 20 == 0:
            print(f"  [com {i}/{len(wanted)}] collected {len(out)}")
        time.sleep(REQUEST_DELAY)
    print(f"[clashofclans-layouts] collected {len(out)} net-new records")
    return out


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--existing", type=Path, required=True)
    parser.add_argument("--out-dir", type=Path, default=Path("tool/data"))
    args = parser.parse_args()

    existing = json.loads(args.existing.read_text(encoding="utf-8"))["bases"]
    seen_payloads = {norm_payload_key(b["link"]) for b in existing}
    seen_images = {b["image"] for b in existing}
    print(f"Loaded {len(existing)} existing bases ({len(seen_payloads)} unique payloads)")

    args.out_dir.mkdir(parents=True, exist_ok=True)
    tasks = (
        ("cocbases_extra.json", fetch_cocbases),
        ("clashofclanslayouts_org.json", fetch_coclayouts_org),
        ("clashofclanslayouts_com.json", fetch_coclayouts_com),
    )
    total_new = 0
    for filename, fn in tasks:
        records = fn(seen_payloads, seen_images)
        dest = args.out_dir / filename
        dest.write_text(
            json.dumps(records, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        total_new += len(records)
        print(f"Wrote {len(records)} records -> {dest}")
    print(f"DONE: {total_new} total net-new records collected")


if __name__ == "__main__":
    main()
