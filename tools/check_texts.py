#!/usr/bin/env python3
"""Checks that the web interface is complete in English and German.

English is the language of the source, the German texts are in the table DE in ui/index.html.
Reported are: a text without a translation, an error message of the firmware without a
translation, a translation nobody uses, and German text outside of the table.
"""
import json
import re
import sys
from html.parser import HTMLParser

# same in both languages, or only a value
SAME = {"FAN-CTRL", "ETH", "MQTT", "WDT", "DASHBOARD", "SYSTEM", "FIRMWARE", "HOST", "PORT", "USER", "PREFIX",
        "GitHub", "Ko-fi", "PayPal", "NAME (a-z 0-9 _ -)", "Upload & Flash", "—", "☀", "·",
        "Topics: prefix/<device>/<name>/speed·set·rpm + …/info/status·version·ip"}

ui = open(sys.argv[1] if len(sys.argv) > 1 else "ui/index.html", encoding="utf-8").read()
ino = open("fan_controller/fan_controller.ino", encoding="utf-8").read()
table = re.search(r"const DE=(\{.*?\n?\});", ui, re.S)
DE = json.loads(table.group(1))
rest = ui.replace(table.group(0), "")
errors = []


class Texts(HTMLParser):
    found, skip = set(), 0

    def handle_starttag(self, tag, attrs):
        self.skip += tag in ("script", "style", "title")
        for k, v in attrs:
            if k in ("title", "placeholder") and v:
                self.found.add(v)

    def handle_endtag(self, tag):
        self.skip -= tag in ("script", "style", "title")

    def handle_data(self, data):
        t = " ".join(data.split())
        if t and not self.skip:
            self.found.add(t)


p = Texts()
p.feed(rest)
script = set(m[1] for m in re.findall(r"\bT\((['\"])(.*?)\1\)", rest))
firmware = set(re.findall(r'apiErr\(c, "([^"]+)"\)', ino)) | set(re.findall(r'apiFail\(c, \d+, "[^"]+", "([^"]+)"\)', ino))
if len(p.found) < 30 or len(script) < 20 or len(firmware) < 10:
    errors.append("too few texts found, the check itself is broken (%d/%d/%d)" % (len(p.found), len(script), len(firmware)))
for name, texts in (("page", p.found - SAME), ("script", script), ("firmware", firmware)):
    for t in sorted(texts):
        if not DE.get(t):
            errors.append("%s: no German text for %r" % (name, t))
for t in sorted(set(DE) - p.found - script - firmware):
    errors.append("unused translation %r" % t)
for n, line in enumerate(rest.split("\n"), 1):
    if re.search(r"[äöüßÄÖÜ]", line.split("// ")[0]):
        errors.append("German text outside of the table: %s" % line.strip()[:80])
for e in errors:
    print("TEXTS: " + e)
if errors:
    sys.exit(1)
print("Texts: %d in English and German, %d of them from the firmware" % (len(DE), len(firmware)))
