"""Single-job Godot Web build and atomic release dashboard."""

import datetime
import hmac
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

DATA = Path("/data")
APP_DIR = Path(__file__).resolve().parent
PUBLISH = Path("/publish")
REPO = DATA / "repository"
PUBLIC_URL = os.environ["PUBLIC_URL"]
ADMIN_PATH = os.environ.get("ADMIN_PATH", "/tiktak-admin/")
GAME_PATH = os.environ.get("GAME_PATH", "/tiktak/")
CSRF = secrets.token_urlsafe(32)
LOCK = threading.Lock()
JOB_LOCK = threading.Lock()
STATE_FILE = DATA / "status.json"
LOG_FILE = DATA / "build.log"
STATE = {"phase": "idle", "running": False, "latest": None, "error": None}
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
MARKER = re.compile(r"<!-- tiktak-release (\{.*?\}) -->")


def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")


def save_state(**updates):
    with LOCK:
        STATE.update(updates)
        temp = STATE_FILE.with_suffix(".tmp")
        temp.write_text(json.dumps(STATE))
        temp.replace(STATE_FILE)


def deployed():
    index = PUBLISH / "index.html"
    if index.exists():
        match = MARKER.search(index.read_text())
        if match:
            return json.loads(match.group(1))
    return None


def run(command, log, cwd=None, timeout=600):
    log.write("\n$ " + " ".join(command) + "\n")
    log.flush()
    subprocess.run(command, cwd=cwd, stdout=log, stderr=subprocess.STDOUT,
                   check=True, timeout=timeout, env={**os.environ, "GIT_TERMINAL_PROMPT": "0"})


def git_output(*args):
    return subprocess.check_output(["git", "-C", str(REPO), *args], text=True,
                                   timeout=30).strip()


def publish(export, commit):
    # Each index refers to immutable assets from one complete release. Existing
    # tabs can finish loading the previous release during an update.
    release_id = commit["sha"][:12] + "-" + secrets.token_hex(4)
    releases = PUBLISH / "releases"
    releases.mkdir(exist_ok=True)
    staging = releases / (".staging-" + release_id)
    target = releases / release_id
    try:
        shutil.copytree(export, staging, ignore=shutil.ignore_patterns("*.import", ".godot"))
        for name in ["index.html", "index.js", "index.pck", "index.wasm"]:
            if not (staging / name).is_file() or (staging / name).stat().st_size == 0:
                raise RuntimeError(f"Export is missing {name}")
        html = (staging / "index.html").read_text()
        if "<head>" not in html:
            raise RuntimeError("Unexpected HTML export: missing <head>")
        manifest_path = staging / "index.manifest.json"
        if manifest_path.exists():
            manifest = json.loads(manifest_path.read_text())
            # Installed apps must launch the current release, not the immutable
            # asset directory from the day they were installed.
            manifest.update(id=GAME_PATH, start_url=GAME_PATH, scope=GAME_PATH,
                            short_name="Tiktak", theme_color="#171222")
            manifest_path.write_text(json.dumps(manifest))
            html, count = re.subn(r'("serviceWorker"\s*:\s*)"[^"]*"',
                                 lambda match: match[1] + json.dumps(GAME_PATH + "service-worker.js"), html)
            if count != 1:
                raise RuntimeError("Unexpected Godot service-worker configuration")
            worker = PUBLISH / ".service-worker-next.js"
            worker.write_text((APP_DIR / "service-worker.js").read_text())
            worker.replace(PUBLISH / "service-worker.js")
        metadata = {**commit, "deployed_at": now(), "release": release_id}
        # Only controlled SHA/date/release identifiers go into the HTML marker.
        marker = json.dumps({k: metadata[k] for k in ["sha", "deployed_at", "release"]})
        html = html.replace("<head>", f'<head>\n<base href="{GAME_PATH}releases/{release_id}/">', 1)
        html += f"\n<!-- tiktak-release {marker} -->\n"
        staging.rename(target)
        temp = PUBLISH / ".index-next.html"
        with temp.open("w") as stream:
            stream.write(html)
            stream.flush()
            os.fsync(stream.fileno())
        temp.replace(PUBLISH / "index.html")
    finally:
        if staging.exists():
            shutil.rmtree(staging)


def update():
    try:
        with LOG_FILE.open("w", buffering=1) as log:
            save_state(phase="fetching", started_at=now(), error=None)
            if not REPO.exists():
                run(["git", "clone", "--single-branch", "--branch", os.environ.get("BRANCH", "main"),
                     os.environ["REPOSITORY"], str(REPO)], log)
            branch = os.environ.get("BRANCH", "main")
            run(["git", "fetch", "origin", branch], log, REPO)
            # This is the service-owned checkout, never a developer's worktree.
            sha = git_output("rev-parse", "FETCH_HEAD")
            run(["git", "checkout", "--force", "--detach", sha], log, REPO)
            commit = {"sha": sha, "subject": git_output("log", "-1", "--format=%s"),
                      "committed_at": git_output("log", "-1", "--format=%cI")}
            save_state(latest=commit, phase="importing")
            run(["godot", "--headless", "--path", str(REPO), "--editor", "--import"], log, timeout=900)
            export = DATA / "export"
            if export.exists():
                shutil.rmtree(export)
            export.mkdir()
            save_state(phase="building")
            run(["godot", "--headless", "--path", str(REPO), "--export-release", "Web",
                 str(export / "index.html")], log, timeout=900)
            # Godot may report script errors while still returning exit code zero.
            if re.search(r"(?:SCRIPT ERROR:|ERROR:)", LOG_FILE.read_text(errors="replace")):
                raise RuntimeError("Godot reported errors; see the build log. The live game was not changed.")
            save_state(phase="publishing")
            publish(export, commit)
            log.write(f"\nPublished {sha} at {now()}\n")
            save_state(phase="success", finished_at=now())
    except Exception as error:
        with LOG_FILE.open("a") as log:
            log.write(f"\nFAILED: {error}\n")
        save_state(phase="failed", error=str(error), finished_at=now())
    finally:
        save_state(running=False)
        JOB_LOCK.release()


class Handler(BaseHTTPRequestHandler):
    def respond(self, code, body, content_type="application/json", extra=None):
        if isinstance(body, str):
            body = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("Referrer-Policy", "no-referrer")
        for key, value in (extra or {}).items():
            self.send_header(key, value)
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/health":
            self.respond(200, '{"ok":true}')
            return
        if self.path == ADMIN_PATH:
            html = (APP_DIR / "dashboard.html").read_text().replace("__CSRF__", CSRF)
            self.respond(200, html, "text/html; charset=utf-8")
        elif self.path == ADMIN_PATH + "status":
            with LOCK:
                state = dict(STATE)
            state["deployed"] = deployed()
            state["game_url"] = PUBLIC_URL + GAME_PATH
            if LOG_FILE.exists():
                with LOG_FILE.open("rb") as log:
                    log.seek(max(0, LOG_FILE.stat().st_size - 40000))
                    state["log"] = ANSI.sub("", log.read().decode(errors="replace"))
            self.respond(200, json.dumps(state))
        else:
            self.respond(404, '{"error":"Not found"}')

    def do_POST(self):
        if self.path != ADMIN_PATH + "update":
            self.respond(404, '{"error":"Not found"}')
            return
        if (self.headers.get("Origin") != PUBLIC_URL or
                not hmac.compare_digest(self.headers.get("X-CSRF-Token", ""), CSRF)):
            self.respond(403, '{"error":"Reload the dashboard and try again"}')
            return
        if not JOB_LOCK.acquire(blocking=False):
            self.respond(409, '{"error":"An update is already running"}')
            return
        save_state(running=True, phase="starting", error=None)
        threading.Thread(target=update, daemon=True).start()
        self.respond(202, '{"ok":true}')


if __name__ == "__main__":
    DATA.mkdir(exist_ok=True)
    templates = DATA / ".local/share/godot/export_templates"
    templates.mkdir(parents=True, exist_ok=True)
    template_link = templates / "4.8.stable"
    if not template_link.exists():
        template_link.symlink_to("/opt/templates/4.8.stable", target_is_directory=True)
    if STATE_FILE.exists():
        STATE.update(json.loads(STATE_FILE.read_text()))
    if STATE.get("running"):
        save_state(running=False, phase="interrupted", error="Container restarted during an update; retry Update.")
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
