import json
import math
import os
import threading
from pathlib import Path

INPUT_USD_PER_MTOK = 0.10
OUTPUT_USD_PER_MTOK = 0.50
CHARS_PER_TOKEN = 1.0
REWRITE_OUTPUT_TOKENS = 4000
TRANSLATE_OUTPUT_TOKENS = 2500
TOWN_OUTPUT_TOKENS = 2500
KEY_VARIABLE = "ANTHROPIC_API_KEY"
MAX_RETRIES = 6


class ModelError(RuntimeError):
    pass


def estimate_input_tokens(request: dict) -> int:
    text = request["system"] + "".join(message["content"] for message in request["messages"])
    text += json.dumps(request["output_config"], ensure_ascii=False)
    return math.ceil(len(text) / CHARS_PER_TOKEN)


def cost(input_tokens: int, output_tokens: int) -> float:
    return (input_tokens * INPUT_USD_PER_MTOK + output_tokens * OUTPUT_USD_PER_MTOK) / 1_000_000


def estimate(request: dict, translation_input: int, rewrite_output: int = REWRITE_OUTPUT_TOKENS) -> dict:
    input_tokens = estimate_input_tokens(request) + translation_input
    output_tokens = rewrite_output + TRANSLATE_OUTPUT_TOKENS
    return {"input_tokens": input_tokens, "output_tokens": output_tokens, "usd": cost(input_tokens, output_tokens)}


def answer_text(response) -> str:
    if response.stop_reason == "refusal":
        raise ModelError("the model declined the request")
    if response.stop_reason == "max_tokens":
        raise ModelError("the reply hit max_tokens")
    texts = [block.text for block in response.content if block.type == "text"]
    if not texts:
        raise ModelError("the reply has no text block")
    return texts[0]


class LiveModel:
    def __init__(self, client=None, save: Path | None = None) -> None:
        self.save = save
        if client is None:
            if not os.environ.get(KEY_VARIABLE):
                raise ModelError(f"{KEY_VARIABLE} is not set")
            import anthropic

            client = anthropic.Anthropic(max_retries=MAX_RETRIES)
        self.client = client
        self.usage = {"input_tokens": 0, "output_tokens": 0}
        self.lock = threading.Lock()

    def complete(self, name: str, request: dict) -> dict:
        response = self.client.messages.create(**request)
        with self.lock:
            self.usage["input_tokens"] += response.usage.input_tokens
            self.usage["output_tokens"] += response.usage.output_tokens
        reply = json.loads(answer_text(response))
        if self.save is not None:
            self.save.mkdir(parents=True, exist_ok=True)
            (self.save / f"{name}.json").write_text(json.dumps(reply, ensure_ascii=False, indent=1), encoding="utf-8")
        return reply


class ReplayModel:
    def __init__(self, folder: Path) -> None:
        self.folder = folder
        self.usage = {"input_tokens": 0, "output_tokens": 0}

    def complete(self, name: str, request: dict) -> dict:
        path = self.folder / f"{name}.json"
        if not path.exists():
            raise ModelError(f"no recorded reply {path}")
        return json.loads(path.read_text(encoding="utf-8"))
