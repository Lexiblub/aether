"""Loads feeds (RSS, RDF, Atom, JSON Feed) and prints the headlines as JSON, one feed per line.

    python3 -I feeds.py load|known <folder for what was there last time> <address>...

"known" asks nobody, and shows what was there last time. A server that says "nothing new" sends
nothing, and the headlines come from that folder, too. For the address of a normal page, it looks
for the feed that the page names."""
import concurrent.futures
import datetime
import email.utils
import hashlib
import html
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as xml

ask = sys.argv[1] == "load"
folder = sys.argv[2]
MOST = 40           # headlines of one feed


def plain(text, longest=300):
    """Text without tags, on one line."""
    text = html.unescape(re.sub(r"<(script|style)\b.*?</\1>|<[^>]*>", " ", text or "", flags=re.S | re.I))
    return re.sub(r"\s+", " ", html.unescape(text)).strip()[:longest]


def when(text):
    """Milliseconds since 1970, or 0."""
    text = (text or "").strip()
    if not text:
        return 0
    for read in (lambda t: email.utils.parsedate_to_datetime(t), lambda t: datetime.datetime.fromisoformat(t.replace("Z", "+00:00"))):
        try:
            time = read(text)
            return int((time if time.tzinfo else time.replace(tzinfo=datetime.timezone.utc)).timestamp() * 1000)
        except (ValueError, TypeError, IndexError, OverflowError):
            pass
    return 0


def name(tag):
    return tag.rsplit("}", 1)[-1].lower()


def child(node, *names):
    """The text of the first child with one of the names, in their order."""
    for wanted in names:
        for part in node:
            if name(part.tag) == wanted and ("".join(part.itertext())).strip():
                return "".join(part.itertext())
    return ""


def link(node, base):
    """RSS writes the address between the tags, Atom into an attribute, with several kinds of links."""
    best = ""
    for part in node:
        if name(part.tag) == "link":
            address = (part.get("href") or part.text or "").strip()
            if address and (not best or part.get("rel", "alternate") == "alternate"):
                best = address
                if part.get("rel", "alternate") == "alternate":
                    break
    if not best:
        for part in node:
            if name(part.tag) == "guid" and (part.text or "").startswith("http") and part.get("isPermaLink") != "false":
                best = part.text.strip()
    best = urllib.parse.urljoin(base, best)
    return best if re.match(r"https?://", best) else ""


def read(data, base):
    """{ title, items: [{ title, link, at, text }] }"""
    if data.lstrip()[:1] == b"{":
        feed = json.loads(data)
        return {"title": plain(feed.get("title")), "items": [
            {"title": plain(i.get("title") or i.get("content_text") or i.get("content_html")), "link": i.get("url") or i.get("external_url") or "",
             "at": when(i.get("date_published") or i.get("date_modified")), "text": plain(i.get("summary") or i.get("content_text") or i.get("content_html"))}
            for i in feed.get("items", [])[:MOST] if re.match(r"https?://", i.get("url") or i.get("external_url") or "")]}
    root = xml.fromstring(data)
    channel = next((n for n in root.iter() if name(n.tag) in ("channel", "feed")), root)
    items = []
    for node in root.iter():
        if name(node.tag) not in ("item", "entry"):
            continue
        address = link(node, base)
        text = plain(child(node, "description", "summary", "content", "encoded"))
        title = plain(child(node, "title")) or text[:120]
        if title and address:
            items.append({"title": title, "link": address, "at": when(child(node, "pubdate", "published", "updated", "date")), "text": "" if text == title else text})
        if len(items) >= MOST:
            break
    return {"title": plain(child(channel, "title")), "items": items}


def fetch(address, known):
    headers = {"User-Agent": "feeds", "Accept": "application/atom+xml, application/rss+xml, application/feed+json, application/xml;q=0.9, */*;q=0.5"}
    if known.get("tag"):
        headers["If-None-Match"] = known["tag"]
    if known.get("changed"):
        headers["If-Modified-Since"] = known["changed"]
    with urllib.request.urlopen(urllib.request.Request(address, headers=headers), timeout=20) as answer:
        return answer.read(8_000_000), answer.url, answer.headers


def named(page, base):
    """The address of the feed that a page names in its head."""
    for tag in re.findall(r"<link\b[^>]*>", page.decode("utf-8", "replace"), flags=re.I):
        parts = {k.lower(): html.unescape(a or b or c) for k, a, b, c in re.findall(r"""([\w-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", tag)}
        if "alternate" in parts.get("rel", "").lower() and re.search(r"rss|atom|feed\+json", parts.get("type", "").lower()) and parts.get("href"):
            return urllib.parse.urljoin(base, parts["href"])
    return ""


def load(address):
    file = os.path.join(folder, hashlib.sha256(address.encode()).hexdigest()[:24] + ".json")
    try:
        with open(file, encoding="utf-8") as old:
            known = json.load(old)
    except (OSError, ValueError):
        known = {}
    problem = ""
    try:
        if not ask:
            raise StopIteration
        feed = known.get("feed") or address
        data, base, headers = fetch(feed, known)
        if re.match(rb"\s*(<!--.*?-->\s*)*(<!doctype html|<html)", data[:4000], flags=re.I | re.S):
            feed = named(data, base)
            if not feed:
                raise xml.ParseError
            data, base, headers = fetch(feed, {})
        known = dict(read(data, base), feed=feed, tag=headers.get("ETag"), changed=headers.get("Last-Modified"))
        with open(file + ".new", "w", encoding="utf-8") as new:
            json.dump(known, new)
        os.replace(file + ".new", file)
    except StopIteration:
        pass
    except urllib.error.HTTPError as e:
        problem = "" if e.code == 304 else f"The server says: {e.code} {e.reason}"
    except xml.ParseError:
        problem = "That is not a feed"
    except OSError:
        problem = "It does not answer"
    except (ValueError, LookupError) as e:
        problem = str(e)[:200]
    return {"address": address, "title": known.get("title", ""), "items": known.get("items", []), "problem": problem}


if __name__ == "__main__":
    os.makedirs(folder, mode=0o700, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for feed in pool.map(load, sys.argv[3:]):
            print(json.dumps(feed), flush=True)
