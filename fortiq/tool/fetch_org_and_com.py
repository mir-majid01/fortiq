#!/usr/bin/env python3
"""Fast incremental fetcher for clashofclanslayouts.org (latest TH18/17/16)
and remaining TH19 pages on clashofclans-layouts.com, plus date backfilling
and spam cleanup across top-site datasets.
"""

from __future__ import annotations

import concurrent.futures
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


def fetch(url: str, timeout: int = 10) -> bytes:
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


def lid_num(url: str) -> int:
    m = re.search(r"layout_(\d+)\.html", url)
    return int(m.group(1)) if m else 0


def fetch_org_page(item: tuple[str, str | None]) -> tuple[str, str | None, str | None]:
    url, mod = item
    try:
        page = fetch(url, timeout=10).decode("utf-8", errors="replace")
        return url, mod, page
    except Exception:
        return url, mod, None


def main() -> None:
    cat_path = Path("assets/data/cleared_catalogue.json")
    existing_cat = json.loads(cat_path.read_text(encoding="utf-8"))["bases"]
    data_dir = Path("tool/data")
    cb_path = data_dir / "cocbases_extra.json"
    org_path = data_dir / "clashofclanslayouts_org.json"
    com_path = data_dir / "clashofclanslayouts_com.json"
    bm_path = data_dir / "basemelon_bases.json"

    cb_records: list[dict] = json.loads(cb_path.read_text(encoding="utf-8"))
    org_records: list[dict] = json.loads(org_path.read_text(encoding="utf-8"))
    com_records: list[dict] = json.loads(com_path.read_text(encoding="utf-8"))
    bm_records: list[dict] = json.loads(bm_path.read_text(encoding="utf-8"))

    # Remove known troll/art spam from earlier pass
    before_com = len(com_records)
    com_records = [
        r
        for r in com_records
        if r.get("type") != "Fun"
        and not SKIP_RE.search(f"{r.get('name','')} {r.get('source_url','')}")
    ]
    if len(com_records) != before_com:
        print(f"[cleanup] removed {before_com - len(com_records)} spam items from com")

    all_existing = existing_cat + cb_records + org_records + com_records + bm_records
    seen_payloads = {norm_payload_key(r["link"]) for r in all_existing}
    seen_images = {r["image"] for r in all_existing}
    seen_ids = {r["id"] for r in all_existing}
    org_urls = {r["source_url"] for r in org_records}
    com_urls = {r["source_url"] for r in com_records}

    # --- 1. clashofclanslayouts.org ---
    xml_org = fetch("https://clashofclanslayouts.org/sitemap-layouts.xml").decode(
        "utf-8", errors="replace"
    )
    org_entries = parse_sitemap_entries(xml_org)
    org_date_map = {u: m for u, m in org_entries if m}
    for r in org_records:
        if not r.get("added"):
            r["added"] = org_date_map.get(r["source_url"], "2026-12-01")
        if r.get("type") == "Home Village":
            r["type"] = infer_type(f"{r.get('name','')} {r.get('description') or ''}", r["source_url"])

    org_th18 = sorted(
        [(u, m) for u, m in org_entries if "/th18/" in u],
        key=lambda x: lid_num(x[0]),
        reverse=True,
    )[:200]
    org_th17 = sorted(
        [(u, m) for u, m in org_entries if "/th17/" in u],
        key=lambda x: lid_num(x[0]),
        reverse=True,
    )[:90]
    org_th16 = sorted(
        [(u, m) for u, m in org_entries if "/th16/" in u],
        key=lambda x: lid_num(x[0]),
        reverse=True,
    )[:60]
    todo_org = [
        (u, m) for u, m in (org_th18 + org_th17 + org_th16) if u not in org_urls
    ]
    print(f"[org] fetching {len(todo_org)} latest TH18/17/16 candidates (4 workers)")
    img_re_org = re.compile(
        r"(https://clashofclanslayouts\.org/storage/photos/[A-Za-z0-9_-]+)\.webp"
    )
    org_added = 0
    done = 0
    org_err = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for url, mod, page in pool.map(fetch_org_page, todo_org):
            done += 1
            if not page:
                org_err += 1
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
                save_json(org_path, org_records)
                print(f"  [org] +{org_added} (done {done}/{len(todo_org)}, err={org_err})")
    save_json(org_path, org_records)
    print(f"[org] done: +{org_added} (total {len(org_records)}, err={org_err})")

    # --- 2. Backfill dates & fetch remaining TH19 pages on clashofclans-layouts.com ---
    sm_com = fetch("https://clashofclans-layouts.com/sitemaps/bases_en.xml.gz").decode(
        "utf-8", errors="replace"
    )
    com_entries = parse_sitemap_entries(sm_com)
    com_date_map = {u: m for u, m in com_entries if m}
    for r in com_records:
        if not r.get("added"):
            r["added"] = com_date_map.get(r["source_url"], "2026-12-01")
    save_json(com_path, com_records)

    todo_com = sorted(
        {
            (u, m)
            for u, m in com_entries
            if "/plans/th_19/" in u
            and u.endswith(".html")
            and u not in com_urls
            and "/troll_" not in u
        }
    )
    print(f"[com] fetching up to {len(todo_com)} remaining TH19 pages (1.0s delay)")
    img_re_com = re.compile(
        r"(?:https://clashofclans-layouts\.com)?(/pics/th19_plans/[a-z0-9_]+/original/[A-Za-z0-9_.-]+\.jpg)"
    )
    com_added = 0
    consecutive_429 = 0
    for i, (url, mod) in enumerate(todo_com, 1):
        try:
            page = fetch(url, timeout=10).decode("utf-8", errors="replace")
            consecutive_429 = 0
        except Exception as e:
            msg = str(e)
            print(f"  [com {i}] err {msg}", file=sys.stderr)
            if "429" in msg or "403" in msg:
                consecutive_429 += 1
                if consecutive_429 >= 5:
                    print("[com] stopping early due to rate limiting")
                    break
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
            save_json(com_path, com_records)
            print(f"  [com] +{com_added} ({i}/{len(todo_com)})")
        time.sleep(1.0)
    save_json(com_path, com_records)
    print(f"[com] done: +{com_added} (total {len(com_records)})")

    print(
        f"SUMMARY: added={org_added + com_added} | "
        f"cb={len(cb_records)} org={len(org_records)} com={len(com_records)} "
        f"top_sites_total={len(cb_records) + len(org_records) + len(com_records)}"
    )


if __name__ == "__main__":
    main()
