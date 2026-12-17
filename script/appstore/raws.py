#!/usr/bin/env python3
"""Captures raw App Store shots on "xpenses 27" from the installed Debug build, for every App Store locale
with its language, region and currency: python3 script/appstore/raws.py <out dir> [locale ...]
Files are <out>/<locale>-<raw>.png, as compose.swift reads them. Set B in sets.json uses these locale keys.

With DUO=<udid> and AGENT_DEVICE=<agent-device command bound to it> set, it takes the unfolded iPhone Duo's shots
instead (2853x2007, landscape): simctl's screenshot doesn't rotate the Duo's inner screen, agent-device's does.
Unfold the simulator first (agent-device fold open).

IPAD=1 with AGENT_DEVICE takes iPad Pro 13-inch landscape screenshots (2752x2064).
Use a separate raw directory and pass ipad as the final argument to compose.swift.
RAWS=1-editor,3-lock retakes only those shots."""
import filecmp
import os
from pathlib import Path
import re
import subprocess
import sys
import time

IPAD = os.environ.get("IPAD")
DUO = os.environ.get("DUO")
AGENT_DEVICE = os.environ.get("AGENT_DEVICE")
U = DUO or "4642F747-2E7A-433D-AEAE-C07CD488B000"
B = "com.levochkaa.xpenses"
REPO = Path(__file__).resolve().parents[2]
OUT = sys.argv[1]
ONLY = sys.argv[2:]  # optional subset of locales

CONFIGS = [
    ("ar-SA", "ar", "ar_SA@calendar=gregorian", "SAR"), ("ca", "ca", "ca_ES", "EUR"), ("cs", "cs", "cs_CZ", "CZK"),
    ("da", "da", "da_DK", "DKK"), ("de-DE", "de", "de_DE", "EUR"), ("el", "el", "el_GR", "EUR"),
    ("en-AU", "en", "en_AU", "AUD"), ("en-CA", "en", "en_CA", "CAD"), ("en-GB", "en", "en_GB", "GBP"),
    ("en-US", "en", "en_US", "USD"), ("es-ES", "es", "es_ES", "EUR"), ("es-MX", "es", "es_MX", "MXN"),
    ("fi", "fi", "fi_FI", "EUR"), ("fr-CA", "fr", "fr_CA", "CAD"), ("fr-FR", "fr", "fr_FR", "EUR"),
    ("he", "he", "he_IL", "ILS"), ("hi", "hi", "hi_IN", "INR"), ("hr", "hr", "hr_HR", "EUR"),
    ("hu", "hu", "hu_HU", "HUF"), ("id", "id", "id_ID", "IDR"), ("it", "it", "it_IT", "EUR"),
    ("ja", "ja", "ja_JP", "JPY"), ("ko", "ko", "ko_KR", "KRW"), ("ms", "ms", "ms_MY", "MYR"),
    ("nl-NL", "nl", "nl_NL", "EUR"), ("no", "nb", "nb_NO", "NOK"), ("pl", "pl", "pl_PL", "PLN"),
    ("pt-BR", "pt-BR", "pt_BR", "BRL"), ("pt-PT", "pt-PT", "pt_PT", "EUR"), ("ro", "ro", "ro_RO", "RON"),
    ("ru", "ru", "ru_RU", "RUB"), ("sk", "sk", "sk_SK", "EUR"), ("sv", "sv", "sv_SE", "SEK"),
    ("th", "th", "th_TH", "THB"), ("tr", "tr", "tr_TR", "TRY"), ("uk", "uk", "uk_UA", "UAH"),
    ("vi", "vi", "vi_VN", "VND"), ("zh-Hans", "zh-Hans", "zh_CN", "CNY"), ("zh-Hant", "zh-Hant", "zh_TW", "TWD"),
]

src = open(f"{REPO}/xpenses/Data/DemoData.swift").read()
SCALE = {k: float(v) for k, v in re.findall(r'"([a-z]{3})": ([0-9.]+)', src)}
PRICES = {"usd": 4.5, "eur": 3.5, "gbp": 3.2, "rub": 250, "uah": 70, "kzt": 900, "try": 90}


def coffee(code):
    code = code.lower()
    if code in PRICES:
        return PRICES[code]
    scaled = 4.5 * SCALE.get(code, 1)
    return round(scaled / 10) * 10 if scaled >= 10 else scaled


def word(lang):
    path = f"{REPO}/xpenses/Localization/{lang}.lproj/Localizable.strings"
    m = re.search(r'^"Coffee" = "(.*)";', open(path).read(), re.M)
    return (m.group(1) if m else "Coffee").lower()


def sh(*args):
    subprocess.run(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


os.makedirs(OUT, exist_ok=True)
if IPAD:
    if not AGENT_DEVICE:
        sys.exit("Set AGENT_DEVICE to the bound iPad driver")
    subprocess.run([AGENT_DEVICE, "settings", "appearance", "light"], check=True)
    subprocess.run([AGENT_DEVICE, "orientation", "landscape-left"], check=True)
elif DUO:
    sh(AGENT_DEVICE, "settings", "appearance", "light")
else:
    sh("xcrun", "simctl", "ui", U, "appearance", "light")
if not IPAD:
    sh("xcrun", "simctl", "status_bar", U, "override", "--time", "9:41", "--batteryState", "charged",
       "--batteryLevel", "100", "--cellularBars", "4", "--wifiBars", "3", "--operatorName", "")

SHOTS = [
    ("1-editor", None), ("2-siri", ["-marketing", "siri"]), ("3-lock", ["-marketing", "lockscreen"]),
    ("4-home", ["-marketing", "homescreen"]), ("5-overview", []), ("6-analytics", ["-tab", "analytics"]),
    ("7-transactions", ["-tab", "transactions"]),
]
if IPAD:
    SHOTS = [shot for shot in SHOTS if shot[0] in ("1-editor", "5-overview", "6-analytics")]
if os.environ.get("RAWS"):
    SHOTS = [shot for shot in SHOTS if shot[0] in os.environ["RAWS"].split(",")]

for asc, lang, region, currency in CONFIGS:
    if ONLY and asc not in ONLY:
        continue
    price = coffee(currency)
    amount = f"{price:g}"
    for raw, extra in SHOTS:
        args = extra if extra is not None else ["-openEditor", f"{word(lang)} {amount}"]
        launch = ["-demo", "-demoCurrency", currency, "-AppleLanguages", f"({lang})", "-AppleLocale", region, *args]
        if IPAD:
            subprocess.run([AGENT_DEVICE, "open", B, "--relaunch", "--no-snapshot",
                            *[part for arg in launch for part in ("--launch-args", arg)]],
                           check=True, stdout=subprocess.DEVNULL)
            time.sleep(5 if raw == "1-editor" else 2)
            subprocess.run([AGENT_DEVICE, "screenshot", f"{OUT}/{asc}-{raw}.png", "--pixel-density", "2"],
                           check=True, stdout=subprocess.DEVNULL)
            continue
        if DUO:
            sh(AGENT_DEVICE, "open", B, "--relaunch", *[part for arg in launch for part in ("--launch-args", arg)])
        else:
            sh("xcrun", "simctl", "terminate", U, B)
            time.sleep(1)
            sh("xcrun", "simctl", "launch", U, B, *launch)
        time.sleep(6)
        if DUO:
            sh(AGENT_DEVICE, "screenshot", f"{OUT}/{asc}-{raw}.png", "--pixel-density", "3")
        else:
            sh("xcrun", "simctl", "io", U, "screenshot", f"{OUT}/{asc}-{raw}.png")
    if IPAD:
        overview = Path(OUT, f"{asc}-5-overview.png")
        editor = Path(OUT, f"{asc}-1-editor.png")
        if overview.exists() and editor.exists() and filecmp.cmp(overview, editor, shallow=False):
            sys.exit(f"{asc}: editor did not open before capture. Retake with RAWS=1-editor.")
    print(asc, flush=True)

if not IPAD:
    sh("xcrun", "simctl", "terminate", U, B)
    sh("xcrun", "simctl", "status_bar", U, "clear")
