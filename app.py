import os, re, time, json, random, threading
from urllib.parse import urljoin, urlparse
from bs4 import BeautifulSoup
from curl_cffi import requests as creq
from flask import Flask, request, jsonify, render_template

app = Flask(__name__)

BASE_URL = "https://nsfwph.org"
DELAY = float(os.environ.get("DELAY", "3"))
TIMEOUT = 25
SOLVER = os.environ.get("FLARESOLVERR_URL", "").strip()
PROXY = os.environ.get("PROXY_URL", "").strip()
IMPERSONATIONS = ["chrome124", "chrome123", "chrome120", "chrome110", "safari17_0", "edge101"]

LOCK = threading.Lock()
CLEARANCE = {"ua": None, "cookies": {}, "ts": 0}
CLEARANCE_TTL = 1500

CHALLENGE_MARKERS = ("just a moment", "checking your browser", "cf-chl",
                     "enable javascript and cookies", "verify you are human",
                     "attention required", "captcha", "hcaptcha", "turnstile")


class ChallengeError(Exception):
    pass


def new_session(impersonate=None):
    s = creq.Session(impersonate=impersonate or random.choice(IMPERSONATIONS))
    if PROXY:
        s.proxies = {"http": PROXY, "https": PROXY}
    s.headers.update({
        "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8",
        "Accept-Language": "en-US,en;q=0.9",
        "Upgrade-Insecure-Requests": "1",
    })
    return s


def is_challenge(status, body):
    if status in (403, 429, 503):
        return True
    if not body:
        return True
    low = body.lower()
    return any(m in low for m in CHALLENGE_MARKERS) and "logout" not in low


def solve_challenge(url):
    if not SOLVER:
        return None
    try:
        r = creq.post(SOLVER.rstrip("/") + "/v1",
                      json={"cmd": "request.get", "url": url, "maxTimeout": 60000},
                      timeout=95)
        d = r.json()
        if d.get("status") != "ok":
            return None
        sol = d.get("solution") or {}
        cookies = {c["name"]: c["value"] for c in sol.get("cookies", [])}
        return sol.get("userAgent"), cookies
    except Exception:
        return None


def apply_clearance(session):
    if not CLEARANCE["cookies"]:
        return False
    for k, v in CLEARANCE["cookies"].items():
        try:
            session.cookies.set(k, v, domain="nsfwph.org")
        except Exception:
            pass
    if CLEARANCE["ua"]:
        session.headers["User-Agent"] = CLEARANCE["ua"]
    return True


def get_page(session, url):
    last = None
    for attempt in range(4):
        if attempt == 0:
            apply_clearance(session)
        try:
            r = session.get(url, timeout=TIMEOUT, allow_redirects=True)
        except Exception as e:
            last = f"REQUEST ERROR: {e}"
            time.sleep(1.5 + attempt)
            continue
        if not is_challenge(r.status_code, r.text):
            return r
        last = f"BLOCKED {r.status_code}"

        if attempt == 1 and SOLVER:
            with LOCK:
                fresh = (time.time() - CLEARANCE["ts"]) > CLEARANCE_TTL or not CLEARANCE["cookies"]
                if fresh:
                    got = solve_challenge(url)
                    if got:
                        CLEARANCE["ua"], CLEARANCE["cookies"], CLEARANCE["ts"] = got[0], got[1], time.time()
                apply_clearance(session)

        session.impersonate = random.choice(IMPERSONATIONS)
        time.sleep(2 + attempt * 1.5 + random.uniform(0, 1.2))

    raise ChallengeError(last or "BLOCKED")


def looks_like_login(response):
    if response is None:
        return True
    if "/login" in response.url.lower():
        return True
    low = response.text.lower()
    return "logout" not in low and 'type="password"' in low


def get_login_form(response):
    soup = BeautifulSoup(response.text, "html.parser")
    form = soup.find("form", id="pageLogin")
    if form is None:
        for cand in soup.find_all("form"):
            if cand.find("input", attrs={"name": "login"}) and cand.find("input", attrs={"name": "password"}):
                form = cand
                break
    return form


def login_account(session, username, password):
    try:
        response = get_page(session, urljoin(BASE_URL, "/login/"))
    except ChallengeError as e:
        return False, f"CLOUDFLARE BLOCKED ({e}) - set FLARESOLVERR_URL or PROXY_URL"

    if looks_like_login(response) and "logout" in response.text.lower():
        return True, "ALREADY LOGGED IN"

    form = get_login_form(response)
    if form is None:
        return False, "FORM NOT FOUND"

    submit_url = urljoin(response.url, form.get("action", "/login/login"))
    data = {}
    for inp in form.find_all("input"):
        name = inp.get("name")
        if not name:
            continue
        if inp.get("type", "text").lower() in ("hidden", "submit"):
            data[name] = inp.get("value", "")
    data.update({"login": username, "password": password, "remember": "1"})
    data.setdefault("cookie_check", "1")
    data.setdefault("redirect", "/account/")

    try:
        r = session.post(submit_url, data=data, timeout=TIMEOUT, allow_redirects=True,
                         headers={"Referer": response.url, "Origin": BASE_URL,
                                  "Content-Type": "application/x-www-form-urlencoded"})
    except Exception as e:
        return False, f"LOGIN REQUEST ERROR: {e}"

    if is_challenge(r.status_code, r.text):
        return False, f"CLOUDFLARE BLOCKED ON POST ({r.status_code})"

    try:
        acc = get_page(session, BASE_URL + "/account/")
    except ChallengeError:
        return False, "CLOUDFLARE BLOCKED ON ACCOUNT PAGE"

    if looks_like_login(acc) or "logout" not in acc.text.lower():
        return False, "LOGIN FAILED (wrong password or token rejected)"
    return True, "LOGIN SUCCESSFUL"
