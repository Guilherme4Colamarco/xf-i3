#!/usr/bin/env python3
"""Asynchronous file and web-bang lookup for the Awesome launcher."""
import json
import fcntl
import os
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "awesome-bangs.json"
CATALOG = "https://services.helium.imput.net/bangs.json"
FALLBACK = {
    "yt": ("YouTube", "https://www.youtube.com/results?search_query={searchTerms}"),
    "gh": ("GitHub", "https://github.com/search?q={searchTerms}"),
    "w": ("Wikipedia", "https://en.wikipedia.org/wiki/Special:Search?search={searchTerms}"),
}


def clean_json(text):
    # Comments and trailing commas occur outside quoted strings in the catalog.
    token = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*[\s\S]*?\*/|,\s*(?=[}\]])')
    return token.sub(lambda m: m.group() if m.group().startswith('"') else "", text)


def read_catalog(path):
    raw = path.read_text(encoding="utf-8")
    return json.loads(clean_json(raw))


def entries(data):
    if isinstance(data, dict):
        data = data.get("bangs", [])
    if not isinstance(data, list):
        return {}
    result = {}
    for item in data:
        if not isinstance(item, dict):
            continue
        name, url, tags = item.get("s"), item.get("u"), item.get("ts", [])
        if isinstance(tags, str):
            tags = [tags]
        if not isinstance(name, str) or not isinstance(url, str) or not isinstance(tags, list):
            continue
        if not url.startswith(("https://", "http://")):
            continue
        for tag in tags:
            if isinstance(tag, str):
                result[tag.lstrip("!").lower()] = (name, url)
    return result


def update():
    try:
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        with CACHE.with_suffix(".lock").open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            if CACHE.exists() and time.time() - CACHE.stat().st_mtime < 7 * 86400:
                return
            with urllib.request.urlopen(CATALOG, timeout=8) as response:
                content = response.read(8 * 1024 * 1024)
            decoded = content.decode("utf-8")
            if len(entries(json.loads(clean_json(decoded)))) < 100:
                return
            temporary = CACHE.with_suffix(".tmp")
            temporary.write_bytes(content)
            os.replace(temporary, CACHE)
    except (OSError, ValueError):
        pass


def emit(kind, title, detail, value):
    fields = [kind, title, detail, value]
    print("\t".join(urllib.parse.quote(str(field), safe="") for field in fields))


def bang(query):
    parts = query.split(maxsplit=1)
    if not parts:
        return
    tag = parts[0].lstrip("!").lower()
    text = parts[1] if len(parts) > 1 else ""
    catalog = dict(FALLBACK)
    try:
        catalog.update(entries(read_catalog(CACHE)))
    except (OSError, ValueError):
        pass
    if tag in catalog:
        name, template = catalog[tag]
        url = template.replace("{searchTerms}", urllib.parse.quote_plus(text))
        emit("web", name, "Pesquisar na web", url)
    else:
        suggestions = sorted(k for k in catalog if k.startswith(tag))[:6]
        if not suggestions:
            emit("hint", "Bang não encontrado", "Confira o atalho e tente novamente", "")
        for key in suggestions:
            emit("hint", "!" + key, catalog[key][0], "")


def files(query):
    if not query.strip():
        return
    roots = []
    for name in ("DOCUMENTS", "DOWNLOAD", "PICTURES"):
        try:
            path = subprocess.check_output(["xdg-user-dir", name], text=True, timeout=2).strip()
            if path and path != str(Path.home()) and Path(path).is_dir():
                roots.append(path)
        except (OSError, subprocess.SubprocessError):
            pass
    extra_roots = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "awesome" / "launcher-paths"
    try:
        for line in extra_roots.read_text(encoding="utf-8").splitlines():
            path = Path(os.path.expandvars(line.strip())).expanduser()
            if line.strip() and not line.lstrip().startswith("#") and path.is_dir():
                roots.append(str(path))
    except OSError:
        pass
    for root in dict.fromkeys(roots):
        try:
            output = subprocess.run(
                ["fd", "--ignore-case", "--fixed-strings", "--max-results", "20", "--", query, root],
                capture_output=True, text=True, timeout=4, check=False,
            ).stdout
        except (OSError, subprocess.SubprocessError):
            continue
        for name in output.splitlines():
            path = Path(name)
            emit("file", path.name, str(path.parent), name)


if __name__ == "__main__":
    action = sys.argv[1] if len(sys.argv) > 1 else ""
    value = sys.argv[2] if len(sys.argv) > 2 else ""
    if action == "update":
        update()
    elif action == "bang":
        bang(value)
    elif action == "files":
        files(value)
