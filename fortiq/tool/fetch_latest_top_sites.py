#!/usr/bin/env python3
"""Expand top-site Clash of Clans catalogues with 500+ latest categorized bases.

Fetches ONLY recent, playable layouts (skipping FWA/letter/troll art spam)
from three robots-allowed top sites, keeping real sitemap ``<lastmod>`` dates:

* ``cocbases.com`` — latest TH18, TH17, TH16 from base-sitemap8/9.xml
* ``clashofclanslayouts.org`` — newest TH18, TH17, TH16 by layout ID
* ``clashofclans-layouts.com`` — remaining TH19 pages with polite 1.1s spacing

Merges cleanly with existing ``tool/data/*.json`` files without duplicates.
"""

from __future__ import annotations

import gzip
import html as html_lib
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
)
OPEN_LAYOUT_RE = re.compile(
    r"https://link\.clashofclans\.com[^\s\"'<>\\)]*action=OpenLayout[^\s\"'<>\\)]*"
)
PAYLOAD_RE = re.compile(r"^TH(\d+):(HV|WB|BB2|BB):[A-Za-z0-9_-]{32}$")
H1_RE = re.compile(r"(?s)<h1[^>]*>(.*?)</h1>")
META_DESC_RE = re.compile(
    r'<meta[^>]+(?:name="description"|property="og:description")[^>]+content="([^"]*)"',
    re.IGNORECASE,
)
SKIP_RE = re.compile(
    r"\b(fwa|farm war alliance|free win|troll|art base|letter|spelling|heart shape|swastika|emoji|meme|funny|joke|name base)\b",
    re.IGNORECASE,
)
TYPE_MAP = (
    ("cwl", "War"),
    ("war", "War"),
    ("farming", "Farm"),
    ("farm", "Farm"),
    ("loot", "Farm"),
    ("trophy", "Trophy"),
    ("legend", "Trophy"),
    ("ranked", "Trophy"),
    ("pushing", "Trophy"),
    ("push", "Trophy"),
    ("defence", "Trophy"),
    ("defense", "Trophy"),
    ("hybrid", "Hybrid"),
    ("progression", "Progress"),
    ("progress", "Progress"),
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
    ("ring", ("ring base", "ring layout", "ring")),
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


def norm_payload_key(link: str) -> str:
    qs = urllib.parse.parse_qs(urllib.parse.urlparse(link).query)
    return (qs.get("id", [""])[0] or "").strip()


def extract_open_layout(page_html: str) -> tuple[str, int, str] | None:
    for raw in OPEN_LAYOUT_RE.findall(page_html):
        candidate = html_lib.unescape(raw).rstrip("'\");,")
        qs = urllib.parse.parse_qs(urllib.parse.urlparse(candidate).query)
        layout_id = qs.get("id", [None])[0]
        if not layout_id:
            continue
        match = PAYLOAD_RE.match(layout_id)
        if match:
            return candidate, int(match.group(1)), match.group(2)
    return None


def infer_type(text: str, url: str) -> str:
    hay = f"{url} {text}".lower()
    for token, label in TYPE_MAP:
        if re.search(rf"(?<![a-z0-9]){re.escape(token)}(?![a-z0-9])", hay):
            return label
    return "War"


def infer_tags(text: str, url: str) -> list[str]:
    hay = " " + re.sub(r"[^a-z0-9]+", " ", f"{url} {text}".lower()) + " "
    out: list[str] = []
    for tag, needles in TAG_MAP:
        for n in needles:
            norm = re.sub(r"[^a-z0-9]+", " ", n.lower()).strip()
            if f" {norm} " in hay:
                out.append(tag)
                break
    return out


def parse_sitemap_entries(xml: str) -> list[tuple[str, str | None]]:
    entries: list[tuple[str, str | None]] = []
    for block in re.findall(r"<url>(.*?)</url>", xml, re.S):
        loc_m = re.search(r"<loc>([^<]+)</loc>", block)
        if not loc_m:
            continue
        mod_m = re.search(r"<lastmod>([^<]+)</lastmod>", block)
        mod = mod_m.group(1)[:10] if mod_m else None
        if mod and not re.match(r"^\d{4}-\d{2}-\d{2}$", mod):
            mod = None
        entries.append((loc_m.group(1).strip(), mod))
    return entries


def save_json(path: Path, data: list[dict]) -> None:
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def main() -> None:
    cat_path = Path("assets/data/cleared_catalogue.json")
    existing_cat = json.loads(cat_path.read_text(encoding="utf-8"))["bases"]
    seen_payloads = {norm_payload_key(b["link"]) for b in existing_cat}
    seen_images = {b["image"] for b in existing_cat}

    data_dir = Path("tool/data")
    cb_path = data_dir / "cocbases_extra.json"
    org_path = data_dir / "clashofclanslayouts_org.json"
    com_path = data_dir / "clashofclanslayouts_com.json"

    cb_records: list[dict] = json.loads(cb_path.read_text(encoding="utf-8"))
    org_records: list[dict] = json.loads(org_path.read_text(encoding="utf-8"))
    com_records: list[dict] = json.loads(com_path.read_text(encoding="utf-8"))
    cb_urls = {r["source_url"] for r in cb_records}
    org_urls = {r["source_url"] for r in org_records}
    com_urls = {r["source_url"] for r in com_records}
    seen_ids = {b["id"] for b in existing_cat} | {
        r["id"] for r in cb_records + org_records + com_records
    }

    # --- 1. cocbases.com latest TH18 + TH17 + TH16 from sitemap8 & sitemap9 ---
    cb_date_map: dict[str, str] = {}
    cb_candidates: list[tuple[str, str | None]] = []
    for sm in (
        "https://cocbases.com/base-sitemap9.xml",
        "https://cocbases.com/base-sitemap8.xml",
    ):
        xml = fetch(sm).decode("utf-8", errors="replace")
        entries = parse_sitemap_entries(xml)
        for u, mod in entries:
            if mod:
                cb_date_map[u] = mod
        if sm.endswith("9.xml"):
            cb_candidates.extend(entries)
        else:
            # Sort newest lastmod first inside TH18/TH17/TH16
            th18 = [(u, m) for u, m in entries if "/town-hall-18/" in u]
            th17 = [(u, m) for u, m in entries if "/town-hall-17/" in u]
            th16 = [(u, m) for u, m in entries if "/town-hall-16/" in u]
            th18.sort(key=lambda x: x[1] or "", reverse=True)
            th17.sort(key=lambda x: x[1] or "", reverse=True)
            cb_candidates.extend(th18[:220] + th17[:130] + th16[:20])

    # Backfill added date on existing cocbases records
    for r in cb_records:
        if not r.get("added") and r["source_url"] in cb_date_map:
            r["added"] = cb_date_map[r["source_url"]]

    img_re_cb = re.compile(
        r'<img[^>]+src="(https://media\.oneclash\.com/optimized/resized-(\d+)-(\d+)w\.webp)"',
        re.IGNORECASE,
    )
    todo_cb = [(u, m) for u, m in cb_candidates if u not in cb_urls]
    print(f"[cocbases] fetching {len(todo_cb)} latest candidates")
    cb_added = 0
    for i, (url, mod) in enumerate(todo_cb, 1):
        try:
            page = fetch(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [cb {i}] err {e}", file=sys.stderr)
            continue
        parsed_link = extract_open_layout(page)
        if not parsed_link:
            continue
        link, hall, marker = parsed_link
        pkey = norm_payload_key(link)
        if pkey in seen_payloads:
            continue
        img_m = img_re_cb.search(page)
        if not img_m:
            continue
        img_id = img_m.group(2)
        image = f"https://media.oneclash.com/optimized/resized-{img_id}-1600w.webp"
        thumb = f"https://media.oneclash.com/optimized/resized-{img_id}-400w.webp"
        if image in seen_images:
            continue
        h1_m = H1_RE.search(page)
        title = clean_text(h1_m.group(1)) if h1_m else f"TH{hall} Layout"
        desc_m = META_DESC_RE.search(page)
        desc = clean_text(desc_m.group(1)) if desc_m else None
        if SKIP_RE.search(f"{title} {desc or ''} {url}"):
            continue
        if desc and "best th" in desc.lower() and "copy links for war" in desc.lower():
            desc = None
        slug_id = url.rstrip("/").split("/")[-1].replace("base-id-", "")
        rec_id = f"cb-th{hall}-{slug_id}"
        if rec_id in seen_ids:
            continue
        base_type = infer_type(f"{title} {desc or ''}", url)
        if re.search(r"layout id:\s*[a-z0-9]+$", title, re.I):
            name = f"TH{hall} {base_type} Base #{slug_id}"
        else:
            name = title[:90]
        seen_ids.add(rec_id)
        seen_payloads.add(pkey)
        seen_images.add(image)
        cb_urls.add(url)
        cb_records.append(
            {
                "id": rec_id,
                "name": name,
                "town_hall": hall,
                "type": base_type,
                "link": link,
                "description": desc[:280] if desc else None,
                "builder": None,
                "tags": infer_tags(f"{title} {desc or ''}", url),
                "added": mod or "2026-12-01",
                "image": image,
                "thumbnail": thumb,
                "source_id": "cocbases",
                "source_url": url,
            }
        )
        cb_added += 1
        if cb_added % 40 == 0:
            print(f"  [cb] +{cb_added} ({i}/{len(todo_cb)})")
        time.sleep(0.18)
    save_json(cb_path, cb_records)
    print(f"[cocbases] done: +{cb_added} (total {len(cb_records)})")

    # --- 2. clashofclanslayouts.org newest TH18/TH17/TH16 by layout ID ---
    xml_org = fetch("https://clashofclanslayouts.org/sitemap-layouts.xml").decode(
        "utf-8", errors="replace"
    )
    org_entries = parse_sitemap_entries(xml_org)
    org_date_map = {u: m for u, m in org_entries if m}
    for r in org_records:
        if not r.get("added") and r["source_url"] in org_date_map:
            r["added"] = org_date_map[r["source_url"]]

    def lid_num(url: str) -> int:
        m = re.search(r"layout_(\d+)\.html", url)
        return int(m.group(1)) if m else 0

    org_th18 = sorted(
        [(u, m) for u, m in org_entries if "/th18/" in u],
        key=lambda x: lid_num(x[0]),
        reverse=True,
    )[:200]
    org_th17 = sorted(
        [(u, m) for u, m in org_entries if "/th17/" in u],
        key=lambda x: lid_num(x[0]),
        reverse=True,
    )[:80]
    org_th16 = sorted(
        [(u, m) for u, m in org_entries if "/th16/" in u],
        key=lambda x: lid_num(x[0]),
        reverse=True,
    )[:50]
    todo_org = [
        (u, m) for u, m in (org_th18 + org_th17 + org_th16) if u not in org_urls
    ]
    print(f"[clashofclanslayouts] fetching {len(todo_org)} latest candidates")
    img_re_org = re.compile(
        r"(https://clashofclanslayouts\.org/storage/photos/[A-Za-z0-9_-]+)\.webp"
    )
    org_added = 0
    for i, (url, mod) in enumerate(todo_org, 1):
        try:
            page = fetch(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [org {i}] err {e}", file=sys.stderr)
            continue
        parsed_link = extract_open_layout(page)
        if not parsed_link:
            continue
        link, hall, marker = parsed_link
        pkey = norm_payload_key(link)
        if pkey in seen_payloads:
            continue
        stems = img_re_org.findall(page)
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
        if SKIP_RE.search(f"{title} {desc or ''} {url}"):
            continue
        prefix = "bh" if marker in ("BB", "BB2") else "th"
        lid = lid_num(url)
        rec_id = f"cclo-{prefix}{hall}-{lid}"
        if rec_id in seen_ids:
            continue
        base_type = infer_type(f"{title} {desc or ''}", url)
        seen_ids.add(rec_id)
        seen_payloads.add(pkey)
        seen_images.add(image)
        org_urls.add(url)
        org_records.append(
            {
                "id": rec_id,
                "name": title[:90],
                "town_hall": hall,
                "type": base_type,
                "link": link,
                "description": desc[:280] if desc else None,
                "builder": None,
                "tags": infer_tags(f"{title} {desc or ''}", url),
                "added": mod or "2026-12-01",
                "image": image,
                "thumbnail": thumb,
                "source_id": "clashofclanslayouts",
                "source_url": url,
            }
        )
        org_added += 1
        if org_added % 40 == 0:
            print(f"  [org] +{org_added} ({i}/{len(todo_org)})")
        time.sleep(0.18)
    save_json(org_path, org_records)
    print(f"[clashofclanslayouts] done: +{org_added} (total {len(org_records)})")

    # --- 3. clashofclans-layouts.com remaining TH19 pages (1.1s polite delay) ---
    sm_com = fetch("https://clashofclans-layouts.com/sitemaps/bases_en.xml.gz").decode(
        "utf-8", errors="replace"
    )
    com_entries = parse_sitemap_entries(sm_com)
    com_date_map = {u: m for u, m in com_entries if m}
    for r in com_records:
        if not r.get("added"):
            r["added"] = com_date_map.get(r["source_url"], "2026-12-01")
    todo_com = sorted(
        {
            (u, m)
            for u, m in com_entries
            if "/plans/th_19/" in u and u.endswith(".html") and u not in com_urls
        }
    )
    print(f"[clashofclans-layouts] fetching {len(todo_com)} remaining TH19 pages")
    img_re_com = re.compile(
        r"(?:https://clashofclans-layouts\.com)?(/pics/th19_plans/[a-z0-9_]+/original/[A-Za-z0-9_.-]+\.jpg)"
    )
    com_added = 0
    for i, (url, mod) in enumerate(todo_com, 1):
        if "/troll_" in url:
            continue
        try:
            page = fetch(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [com {i}] err {e}", file=sys.stderr)
            time.sleep(1.5)
            continue
        parsed_link = extract_open_layout(page)
        if not parsed_link:
            time.sleep(1.0)
            continue
        link, hall, _marker = parsed_link
        pkey = norm_payload_key(link)
        if pkey in seen_payloads:
            time.sleep(1.0)
            continue
        img_m = img_re_com.search(page)
        if not img_m:
            time.sleep(1.0)
            continue
        rel = img_m.group(1)
        image = f"https://clashofclans-layouts.com{rel}"
        thumb = f"https://clashofclans-layouts.com{rel.replace('/original/', '/preview/')}"
        if image in seen_images:
            time.sleep(1.0)
            continue
        h1_m = H1_RE.search(page)
        raw_title = clean_text(h1_m.group(1)) if h1_m else f"TH{hall} Layout"
        title = re.sub(
            r"\s*-\s*best plan\s*/\s*layout.*$", "", raw_title, flags=re.I
        ).strip()
        title = re.sub(r"\s*with Link,?\s*", " ", title, flags=re.I).strip()
        title = re.sub(r"\s{2,}", " ", title)
        desc_m = META_DESC_RE.search(page)
        desc = clean_text(desc_m.group(1)) if desc_m else None
        if SKIP_RE.search(f"{raw_title} {desc or ''} {url}"):
            time.sleep(1.0)
            continue
        slug = url.rstrip("/").split("/")[-1].replace(".html", "")
        rec_id = f"cclc-th{hall}-{slug}"
        if rec_id in seen_ids:
            time.sleep(1.0)
            continue
        base_type = infer_type(f"{raw_title} {slug}", url)
        seen_ids.add(rec_id)
        seen_payloads.add(pkey)
        seen_images.add(image)
        com_urls.add(url)
        com_records.append(
            {
                "id": rec_id,
                "name": f"{title[:80]} (#{slug.split('_')[-1]})"
                if "#" not in title
                else title[:90],
                "town_hall": hall,
                "type": base_type,
                "link": link,
                "description": desc[:280] if desc else None,
                "builder": None,
                "tags": infer_tags(f"{raw_title} {desc or ''}", url),
                "added": mod or "2026-12-01",
                "image": image,
                "thumbnail": thumb,
                "source_id": "clashofclans-layouts",
                "source_url": url,
            }
        )
        com_added += 1
        if com_added % 10 == 0:
            print(f"  [com] +{com_added} ({i}/{len(todo_com)})")
        time.sleep(1.1)
    save_json(com_path, com_records)
    print(f"[clashofclans-layouts] done: +{com_added} (total {len(com_records)})")

    print(
        f"SUMMARY: added={cb_added + org_added + com_added} | "
        f"top_sites_total={len(cb_records) + len(org_records) + len(com_records)}"
    )


if __name__ == "__main__":
    main()
