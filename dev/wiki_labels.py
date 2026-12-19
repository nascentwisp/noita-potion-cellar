"""Makes files/wiki_labels.lua: for each of the game's materials that shares its name with
another, what the Noita wiki calls it among them (chosen in play: the wiki is the reference
for these names).

The wiki (https://noita.wiki.gg, text under CC BY-NC-SA 3.0) has a page for a material, with
a box at its top right that has a tab for each material the page covers: the tab's label, the
material's name and its id. This reads every page with such a box through the wiki's API and
gives each material of tests/support/game_materials.txt (the game's own list of the ones
with a shared name, and the solids and fires a flask's reactions make that share one) a
label by one rule:

  * the label is its tab's label (its name on the wiki where it has no tab and the wiki's
    name isn't the game's), without the words the game's name has already ("Molten Red" on
    the Plastic page is "Red" for a Molten Plastic); none is the name alone;
  * where two of one name would then read the same, each has the words of its page's title
    before it that the name hasn't ("Smoking" for the Molten Steel of the Smoking Steel
    page);
  * the materials of BY_HAND have the label given there, whatever the wiki says (chosen in
    play).

It stops, writing nothing, when a material isn't on the wiki or two of a name still read the
same. It also prints what the wiki has that the game's lists of liquids, powders and gases
haven't, for a look.

Usage (from the mod folder): python dev/wiki_labels.py
"""
import collections
import datetime
import json
import re
import sys
import time
import urllib.parse
import urllib.request

API = "https://noita.wiki.gg/api.php"
AGENT = "Mozilla/5.0 (compatible; wiki-reader)"
GAME = "tests/support/game_materials.txt"
OUT = "files/wiki_labels.lua"
# The labels set by hand (chosen in play): the id, then the label the rule gives it, which the
# script checks is still the wiki's, and the label it has here ("" for the name alone).
BY_HAND = {
    "mushroom": ("Normal", ""),                # Fungal Spore: the name alone
    "ice": ("Powder", ""),                     # Ice: the name alone
    "shock_powder": ("Shock Powder", "Shock"), # Fungal Soil - Shock: every soil is a powder
    "meat_slime_sand": ("Sand", ""),           # Slimy Meat: the name alone (the other is Unstable)
    "steel_static_molten": ("Static", ""),     # Molten Steel: the name alone (its solid is the game's "steel")
    "ceiling_plant_material": ("Ceiling", ""), # Seed: the name alone (the vines, met in most biomes)
}
# The same, for a name that a liquid or a powder shares with a solid or a fire (what only a
# flask's reactions make): set so that the liquid or powder, the one a player meets, is the
# name alone as far as it can be, as Ice is above (not chosen in play), and the solid is
# "Solid", the list's word for its type, where the wiki says "Static" (chosen in play).
BY_HAND_SOLIDS = {
    "concrete_sand": ("Dust", ""),                    # Concrete: the name alone
    "concrete_static": ("", "Solid"),                 # Concrete - Solid
    "ice_static": ("Static", "Solid"),                # Ice - Solid
    "endslime": ("Static", "Solid"),                  # Hell Slime - Solid
    "endslime_blood": ("Blood", ""),                  # Hell Slime: the name alone (the solid is Solid)
    "liquid_fire": ("Generic (Potion)", "Potion"),    # Fire - Potion (chosen in play; Liquid Fire is another material's name); Fire is the fire
}
BY_HAND.update(BY_HAND_SOLIDS)


def ask(params):
    url = API + "?" + urllib.parse.urlencode(dict(params, format="json"))
    request = urllib.request.Request(url, headers={"User-Agent": AGENT})
    with urllib.request.urlopen(request, timeout=60) as answer:
        return json.loads(answer.read().decode("utf-8"))


def pages_with_the_box():
    titles, more = [], {}
    while True:
        r = ask(dict({"action": "query", "list": "embeddedin", "eititle": "Template:Infobox material",
                      "eilimit": "500", "einamespace": "0"}, **more))
        titles += [p["title"] for p in r["query"]["embeddedin"]]
        if "continue" not in r:
            break
        more = r["continue"]
        time.sleep(0.5)
    pages = {}
    for i in range(0, len(titles), 40):
        r = ask({"action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
                 "titles": "|".join(titles[i:i + 40])})
        for p in r["query"]["pages"].values():
            pages[p["title"]] = p["revisions"][0]["slots"]["main"]["*"]
        time.sleep(0.5)
    return pages


def boxes(text):
    """Each {{Infobox material ...}} of a page, as its parameters."""
    found, at = [], 0
    while True:
        m = re.search(r"\{\{\s*[Ii]nfobox material", text[at:])
        if not m:
            return found
        start = at + m.start()
        depth, i, parts, part = 0, start, [], ""
        while i < len(text):
            two = text[i:i + 2]
            if two in ("{{", "[["):
                depth += 1
                part += two if depth > 1 else ""
                i += 2
            elif two in ("}}", "]]"):
                depth -= 1
                i += 2
                if depth == 0:
                    break
                part += two
            elif text[i] == "|" and depth == 1:
                parts.append(part)
                part = ""
                i += 1
            else:
                part += text[i]
                i += 1
        parts.append(part)
        params = {}
        for p in parts[1:]:
            if "=" in p:
                key, value = p.split("=", 1)
                params[key.strip()] = value.strip()
        found.append(params)
        at = i


def wiki_materials(pages):
    """id -> { page, tab, name, type } for every tab of every box."""
    found = {}
    for title in sorted(pages):
        for params in boxes(pages[title]):
            numbers = {1} | {int(m.group(1)) for key in params for m in [re.match(r"id(\d+)$", key)] if m}
            for n in sorted(numbers):
                def of(key):
                    if n > 1:
                        return params.get(key + str(n), "")
                    return params.get(key, params.get(key + "1", ""))
                if of("id"):
                    found[of("id")] = {"page": title, "tab": of("tab"), "name": of("name"), "type": of("type")}
    return found


def words(text):
    return [w for w in re.split(r"[\s\-]+", text) if w]


def without(text, has):
    """text without the words that `has` (lower-case words) holds."""
    return " ".join(w for w in words(text) if w.lower() not in has)


def main():
    game = []
    for line in open(GAME, encoding="utf-8"):
        m = re.match(r"^([^#=][^=]*)=([^=]+)=(\w)\s*$", line)
        if m:
            game.append({"name": m.group(1), "id": m.group(2)})
    wiki = wiki_materials(pages_with_the_box())
    missing = [g["id"] for g in game if g["id"] not in wiki]
    if missing:
        sys.exit("not on the wiki: " + ", ".join(missing))

    groups = collections.OrderedDict()
    for g in game:
        groups.setdefault(" ".join(words(g["name"].lower())), []).append(g)
    clashes = []
    for name, group in groups.items():
        has = set(name.split())
        for g in group:
            w = wiki[g["id"]]
            wiki_name = w["name"].replace("*", "").strip()
            raw = w["tab"] or (wiki_name if " ".join(words(wiki_name.lower())) != name else "")
            g["label"] = without(raw, has)
        times = collections.Counter(g["label"] for g in group)
        for g in group:
            if times[g["label"]] > 1:
                had = has | {w.lower() for w in words(g["label"])}
                g["label"] = " ".join(x for x in (without(wiki[g["id"]]["page"], had), g["label"]) if x)
        for g in group:
            if g["id"] in BY_HAND:
                wikis, ours = BY_HAND[g["id"]]
                if g["label"] != wikis:
                    sys.exit("%s is %r on the wiki now, not %r: see BY_HAND" % (g["id"], g["label"], wikis))
                g["label"] = ours
        times = collections.Counter(g["label"] for g in group)
        clashes += [name + ": " + repr(label) for label, n in times.items() if n > 1]
    if clashes:
        sys.exit("two of a name still read the same: " + "; ".join(clashes))

    today = datetime.date.today().isoformat()
    out = [
        "-- What the Noita wiki calls each of the game's materials that shares its name with",
        "-- another: the material's id, then its label among the materials of that name (\"\" for",
        "-- the one that is the name alone). Made by dev/wiki_labels.py, which has the rule, from",
        "-- the wiki's material pages as they were on " + today + ": not edited by hand.",
        "-- (" + ", ".join(sorted(set(BY_HAND) - set(BY_HAND_SOLIDS))) + ": as the script's own list has them, chosen in play.)",
        "-- (" + ", ".join(sorted(BY_HAND_SOLIDS)) + ": as its second list has them, so that a liquid or powder is the name alone beside a solid or a fire, and a solid is Solid where the wiki says Static.)",
        "-- The labels are the wiki's (https://noita.wiki.gg, CC BY-NC-SA 3.0).",
        "PC.wiki_labels = {",
    ]
    for name, group in groups.items():
        out.append("\t-- " + name)
        for g in sorted(group, key=lambda g: (g["label"] != "", g["label"].lower(), g["id"])):
            out.append('\t%s = "%s",' % (g["id"], g["label"]))
    out.append("}")
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("%s: %d materials of %d names" % (OUT, len(game), len(groups)))

    # for a look: what the wiki has of the kinds the cellar lists
    kinds = collections.Counter(w["type"] or "(none)" for w in wiki.values())
    print("the wiki's materials by type:", dict(kinds))


if __name__ == "__main__":
    main()
