import http.client
import json
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from collections.abc import Callable

USER_AGENT = "jr-stations-map-data/0.1 (https://github.com/deliton/jr-stations-map)"
RETRY_STATUSES = {429, 500, 502, 503, 504}
TIMEOUT = 120.0
SERVER_WAIT = 10.0
ATTEMPTS = 6

Opener = Callable[[urllib.request.Request, float], bytes]


def default_opener(request: urllib.request.Request, timeout: float) -> bytes:
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return response.read()


def retry_delay(error: urllib.error.HTTPError, attempt: int) -> float:
    header = error.headers.get("Retry-After") if error.headers else None
    if header and header.isdigit():
        return float(header)
    return SERVER_WAIT * 2**attempt


def request_json(
    url: str,
    data: dict[str, str] | None = None,
    opener: Opener = default_opener,
    sleep: Callable[[float], None] = time.sleep,
    attempts: int = ATTEMPTS,
    timeout: float = TIMEOUT,
) -> dict:
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    headers = {"User-Agent": USER_AGENT, "Accept": "application/json"}
    request = urllib.request.Request(url, data=body, headers=headers)
    for attempt in range(attempts):
        try:
            return json.loads(opener(request, timeout))
        except urllib.error.HTTPError as error:
            if error.code not in RETRY_STATUSES or attempt == attempts - 1:
                raise
            sleep(retry_delay(error, attempt))
        except (TimeoutError, ConnectionError, urllib.error.URLError, http.client.HTTPException, json.JSONDecodeError):
            if attempt == attempts - 1:
                raise
            sleep(float(2**attempt))
    raise RuntimeError("unreachable")


class Throttle:
    def __init__(self, request, interval: float, clock=time.monotonic, sleep=time.sleep) -> None:
        self.request = request
        self.interval = interval
        self.clock = clock
        self.sleep = sleep
        self.lock = threading.Lock()
        self.next_slot = 0.0

    def __call__(self, url: str, data: dict[str, str] | None = None) -> dict:
        with self.lock:
            now = self.clock()
            wait = self.next_slot - now
            self.next_slot = max(now, self.next_slot) + self.interval
        if wait > 0:
            self.sleep(wait)
        return self.request(url, data)
