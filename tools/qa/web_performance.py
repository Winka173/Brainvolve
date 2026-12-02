"""Measure local Chrome release readiness and Memory Grid frame intervals."""

import argparse
import functools
import json
import math
import platform
import re
import statistics
import threading
from datetime import datetime, timezone
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, enable_semantics, observe_errors, press


OBSERVE = """
window.cogniviaMetrics = {lcpMs: null, longTasks: [], frames: [], collecting: false};
const stats = window.cogniviaMetrics;
if (PerformanceObserver.supportedEntryTypes.includes('largest-contentful-paint')) {
  new PerformanceObserver(list => {
    stats.lcpMs = list.getEntries().at(-1)?.startTime ?? stats.lcpMs;
  }).observe({type: 'largest-contentful-paint', buffered: true});
}
if (PerformanceObserver.supportedEntryTypes.includes('longtask')) {
  new PerformanceObserver(list => stats.longTasks.push(...list.getEntries().map(entry => entry.duration)))
    .observe({type: 'longtask', buffered: true});
}
let previous;
function recordFrame(timestamp) {
  if (stats.collecting) {
    if (previous != null && !document.hidden) stats.frames.push(timestamp - previous);
    previous = timestamp;
  } else {
    previous = undefined;
  }
  requestAnimationFrame(recordFrame);
}
requestAnimationFrame(recordFrame);
"""


def p95(values):
    return sorted(values)[math.ceil(.95 * len(values)) - 1]


def play(page):
    pace = page.get_by_role("switch", name=re.compile("Self-paced preview"))
    expect(pace).to_be_enabled()
    pace.click()
    press(page, "Start session")
    page.evaluate("window.cogniviaMetrics.collecting = true")
    for round_number in range(1, 6):
        expect(page.get_by_text(f"Round {round_number} of 5", exact=True)).to_be_visible()
        targets = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
        expect(targets).to_have_count(3)
        marked = targets.all_text_contents()
        press(page, "Hide marks")
        for label in marked:
            press(page, label.removesuffix(", marked"))
        press(page, "Check answer")
        press(page, "See results" if round_number == 5 else "Next round")
    expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
    return page.evaluate("""
      () => {
        window.cogniviaMetrics.collecting = false;
        return window.cogniviaMetrics.frames;
      }
    """)


def measure(build):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                report = {
                    "capturedUtc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                    "host": platform.platform(),
                    "browser": f"Chrome {browser.version}",
                    "workload": "Five fresh Chrome contexts then five real self-paced Memory Grid rounds in the fifth context.",
                    "network": "Local HTTP without throttling or an active service worker",
                    "viewport": [1280, 800],
                    "samples": [],
                    "javascriptBytes": (build / "main.dart.js").stat().st_size,
                }
                for attempt in range(5):
                    context = browser.new_context(
                        viewport={"width": 1280, "height": 800},
                        locale="en-US", service_workers="block",
                    )
                    context.add_init_script(OBSERVE)
                    page = context.new_page()
                    errors = []
                    external = []
                    observe_errors(page, errors)

                    def request(route):
                        if route.request.url.startswith(url):
                            route.continue_()
                        else:
                            external.append(route.request.url)
                            route.abort()

                    context.route("http*://**/*", request)
                    page.goto(url, wait_until="domcontentloaded")
                    enable_semantics(page)
                    expect(button(page, "Play Memory Grid")).to_be_enabled()
                    sample = page.evaluate("""
                      () => {
                        const navigation = performance.getEntriesByType('navigation')[0];
                        return {
                          homeReadyMs: performance.now(),
                          initialResponseMs: navigation.responseStart,
                          domContentLoadedMs: navigation.domContentLoadedEventEnd,
                          lcpMs: cogniviaMetrics.lcpMs,
                          longTaskCount: cogniviaMetrics.longTasks.length,
                          resourceRequests: performance.getEntriesByType('resource').length
                        };
                      }
                    """)
                    press(page, "Play Memory Grid")
                    expect(button(page, "Start session")).to_be_enabled()
                    sample["gameReadyMs"] = page.evaluate("performance.now()")
                    report["samples"].append({
                        name: round(value, 2) if value is not None else None
                        for name, value in sample.items()
                    })
                    if attempt == 4:
                        frames = play(page)
                        assert len(frames) >= 30
                        report["memoryRoundFrames"] = {
                            "samples": len(frames),
                            "p50IntervalMs": round(statistics.median(frames), 2),
                            "p95IntervalMs": round(p95(frames), 2),
                            "maxIntervalMs": round(max(frames), 2),
                        }
                        session = context.new_cdp_session(page)
                        session.send("Performance.enable")
                        metrics = session.send("Performance.getMetrics")["metrics"]
                        report["liveJsHeapBytes"] = int(next(
                            metric["value"] for metric in metrics if metric["name"] == "JSHeapUsedSize"
                        ))
                    assert not errors and not external, (errors, external)
                    context.close()
                for name in ("homeReadyMs", "gameReadyMs"):
                    report[name + "Median"] = round(statistics.median(
                        sample[name] for sample in report["samples"]
                    ), 2)
                return report
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--output", default="build/web-performance.json")
    args = parser.parse_args()
    findings = measure(Path(args.build).resolve())
    encoded = json.dumps(findings, indent=2) + "\n"
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(encoded, encoding="utf-8")
    print(encoded)


if __name__ == "__main__":
    main()
