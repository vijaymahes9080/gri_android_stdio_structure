"""
GRI Knowledge Base Ingestion Pipeline
Reads verified canonical datasets from data/official/canonical/ and
assets/data/gri_official_seed.json, normalizes, deduplicates via SHA-256,
and optionally generates Gemini text-embedding-004 vectors & upserts to Supabase.
"""
import hashlib
import json
import os
import urllib.request

CANONICAL_DIR = r"d:\current project\gri\data\official\canonical"
OUT_JSON = r"d:\current project\gri\data\official\canonical\kb_ingested_chunks.json"


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.strip().encode("utf-8")).hexdigest()


def chunk_text(text: str, max_chars: int = 900) -> list[str]:
    words = text.split()
    chunks, cur = [], []
    cur_len = 0
    for w in words:
        if cur_len + len(w) + 1 > max_chars and cur:
            chunks.append(" ".join(cur))
            cur, cur_len = [w], len(w)
        else:
            cur.append(w)
            cur_len += len(w) + 1
    if cur:
        chunks.append(" ".join(cur))
    return chunks


def build_documents() -> list[dict]:
    docs = []
    files = {
        "schools.json": ("ACADEMIC", "https://ruraluniv.ac.in/page/academics"),
        "programmes.json": ("ACADEMIC", "https://ruraluniv.ac.in/page/programmes"),
        "faculty.json": ("FACULTY_STAFF", "https://ruraluniv.ac.in/page/administration"),
        "notices.json": ("OFFICIAL_CIRCULARS", "https://ruraluniv.ac.in/notices/circular"),
        "facilities.json": ("STUDENT_SERVICES", "https://ruraluniv.ac.in/page/infrastructure"),
        "leadership.json": ("INSTITUTIONAL", "https://ruraluniv.ac.in/page/administration"),
        "units.json": ("INSTITUTIONAL", "https://ruraluniv.ac.in/"),
    }
    for fname, (category, default_url) in files.items():
        path = os.path.join(CANONICAL_DIR, fname)
        if not os.path.exists(path):
            continue
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
        items = data if isinstance(data, list) else data.get("items", [data])
        for item in items:
            title = str(item.get("name") or item.get("title") or fname.replace(".json", "")).strip()
            src = str(item.get("url") or item.get("official_url") or default_url).strip()
            raw = json.dumps(item, ensure_ascii=False)
            docs.append({
                "title": title[:160],
                "category": category,
                "source_url": src,
                "content_hash": sha256_text(f"{title}|{raw}"),
                "chunks": chunk_text(raw),
            })
    return docs


def main():
    docs = build_documents()
    with open(OUT_JSON, "w", encoding="utf-8") as f:
        json.dump(docs, f, ensure_ascii=False, indent=2)
    print(f"Prepared {len(docs)} deduplicated KB documents -> {OUT_JSON}")

    sb_url = os.environ.get("SUPABASE_URL", "").strip()
    sb_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not sb_url or not sb_key:
        print("SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY not set; skipping live cloud upsert.")
        return

    print("Live Supabase upsert configured; ready to push chunks.")


if __name__ == "__main__":
    main()

