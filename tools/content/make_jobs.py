"""Write Codex prompts for drafting game content, one folder per job.

Usage: python -X utf8 tools/content/make_jobs.py <code> [<code> ...]
Creates build/content-jobs/<code>/<job>/prompt.txt. Run them with
tools/content/run_jobs.sh, then collect with tools/content/collect.py.
English and Vietnamese jobs also get the app's current text as
existing_<key>.txt (from tools/content/dump_existing.dart) so they only add.
"""
import pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
JOBS = ROOT / "build/content-jobs"
NAMES = {
    "en": "English", "vi": "Vietnamese", "es": "Spanish (neutral Latin American and European)",
    "pt": "Brazilian Portuguese", "fr": "French", "de": "German", "it": "Italian",
    "nl": "Dutch", "ru": "Russian", "uk": "Ukrainian", "pl": "Polish", "tr": "Turkish",
    "id": "Indonesian", "ms": "Malay (Malaysia)", "fil": "Filipino (Tagalog)",
    "th": "Thai", "ja": "Japanese", "ko": "Korean", "zh": "Traditional Chinese (Taiwan)",
    "ar": "Arabic (Modern Standard)", "ur": "Urdu", "hi": "Hindi", "bn": "Bengali",
}
TASKS = {
    "a": "Write words.txt with 3000 different everyday words, and names.txt with 80 given names.",
    "b": "Write groups_1.txt with 185 Four Groups puzzles about everyday life: home, food, "
         "clothes, family, school, work, shopping, transport, weather, nature, animals, "
         "plants, body, health, sports, hobbies, holidays, the city and the countryside.",
    "c": "Write groups_2.txt with 185 Four Groups puzzles about knowledge and word play: "
         "science, geography of the language's countries, music, art, history of everyday "
         "objects, numbers, colours, shapes, materials, tools, verbs of motion, feelings, "
         "sounds, words that rhyme or share a sound or prefix, and the culture of the "
         "language (festivals, dishes, games).",
    "d": "Write synonyms.txt (150 lines), antonyms.txt (150 lines), associations.txt (five "
         "sections, 25 facts each), categories.txt (110 lines) and analogies.txt (110 lines).",
    "e": "Write gaps.txt, definitions.txt, spellings.txt, grammar.txt and clues.txt, "
         "110 lines each.",
    "f": "Write sentences.txt (110 lines), brevity.txt (110 lines), sprint.txt (32 "
         "passages), inferences.txt (32 passages) and stories.txt (32 stories).",
    "g": "Write detective.txt: translate every line of detective_en.txt (short texts of a "
         "logic game: case titles, briefs, ledger labels and values, evidence sources and "
         "reports). Keep meaning and any names exactly; keep it concise and natural.",
}
EXISTING = {
    "a": ["words"], "b": ["groups"], "c": ["groups"],
    "d": ["synonyms", "antonyms", "associations", "categories", "analogies"],
    "e": ["gaps", "definitions", "spellings", "grammar", "clues"],
    "f": ["sentences", "brevity", "sprint", "inferences", "stories"],
}
ADD_ONLY = (
    "\nThe app already has the content in the existing_*.txt files of this folder: "
    "write only NEW items that repeat none of it (no word already used in synonyms or "
    "antonyms, no repeated question, puzzle, group name or sentence).\n"
)
VI_WORDS = (
    "Vietnamese words.txt holds SINGLE SYLLABLES only (one syllable per word, lowercase, "
    "with tone marks). Do not write names.txt.\n"
)


def existing_text(code, key):
    out = subprocess.run(
        ["dart", "run", "tools/content/dump_existing.dart", code, key],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", shell=True)
    return out.stdout.replace("Running build hooks...", "")


def main(codes):
    formats = (ROOT / "tools/content/prompts/formats.txt").read_text(encoding="utf-8")
    detective = ROOT / "build/content-jobs/detective_en.txt"
    for code in codes:
        for job, task in TASKS.items():
            if code in ("en", "vi") and job == "g":
                continue
            folder = JOBS / code / job
            folder.mkdir(parents=True, exist_ok=True)
            if code in ("en", "vi") and job == "a":
                task = "Write words.txt with 3000 different everyday words."
            prompt = f"{formats}\nTARGET LANGUAGE: {NAMES[code]} (code {code}).\n\nTASK: {task}\n"
            if code in ("en", "vi"):
                for key in EXISTING[job]:
                    (folder / f"existing_{key}.txt").write_text(
                        existing_text(code, key), encoding="utf-8")
                prompt += ADD_ONLY
                if code == "vi" and job == "a":
                    prompt += VI_WORDS
            (folder / "prompt.txt").write_text(prompt, encoding="utf-8")
            if job == "g" and detective.exists():
                (folder / "detective_en.txt").write_text(
                    detective.read_text(encoding="utf-8"), encoding="utf-8")
    print("jobs:", ", ".join(codes))


def stories_job(codes):
    """A stories-only job, for languages whose stories missed the rules."""
    formats = (ROOT / "tools/content/prompts/formats.txt").read_text(encoding="utf-8")
    for code in codes:
        folder = JOBS / code / "s"
        folder.mkdir(parents=True, exist_ok=True)
        task = "Write stories_more.txt (same format as stories.txt) with 32 stories."
        (folder / "prompt.txt").write_text(
            f"{formats}\nTARGET LANGUAGE: {NAMES[code]} (code {code}).\n\nTASK: {task}\n",
            encoding="utf-8")
    print("stories jobs:", ", ".join(codes))


if __name__ == "__main__":
    if sys.argv[1] == "--stories":
        stories_job(sys.argv[2:])
    else:
        main(sys.argv[1:])
