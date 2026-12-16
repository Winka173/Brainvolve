"""Write Codex prompts for drafting game content, one folder per job.

Usage: python -X utf8 tools/content/make_jobs.py <code> [<code> ...]
Creates build/content-jobs/<code>/<job>/prompt.txt. Run them with
tools/content/run_jobs.sh, then collect with tools/content/collect.py.
"""
import pathlib, re, sys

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


def main(codes):
    formats = (ROOT / "tools/content/prompts/formats.txt").read_text(encoding="utf-8")
    detective = (ROOT / "build/content-jobs/detective_en.txt")
    for code in codes:
        for job, task in TASKS.items():
            folder = JOBS / code / job
            folder.mkdir(parents=True, exist_ok=True)
            prompt = f"{formats}\nTARGET LANGUAGE: {NAMES[code]} (code {code}).\n\nTASK: {task}\n"
            (folder / "prompt.txt").write_text(prompt, encoding="utf-8")
            if job == "g" and detective.exists():
                (folder / "detective_en.txt").write_text(
                    detective.read_text(encoding="utf-8"), encoding="utf-8")
    print("jobs:", ", ".join(codes))


if __name__ == "__main__":
    main(sys.argv[1:])
