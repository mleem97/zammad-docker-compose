#!/usr/bin/env python3
"""Three-way merge Compose after excluding only Renovate-owned version defaults."""
import pathlib
import re
import subprocess
import sys
import tempfile

KEYS = ("VERSION", "ELASTICSEARCH_VERSION", "MEMCACHE_VERSION", "POSTGRES_VERSION", "REDIS_VERSION")

def git(*args):
    return subprocess.check_output(["git", *args], text=True)

def normalize(text):
    versions = {}
    for key in KEYS:
        pattern = re.compile(r"\$\{" + key + r":-([^}]+)\}")
        matches = pattern.findall(text)
        if len(matches) != 1:
            raise ValueError(f"Expected exactly one default for {key}; inspect upstream changes")
        versions[key] = matches[0]
        text = pattern.sub(lambda _: "${" + key + ":-__FORK_PIN_" + key + "__}", text)
    return text, versions

def main():
    ours, upstream = sys.argv[1:]
    base = git("merge-base", ours, upstream).strip()
    with tempfile.TemporaryDirectory() as directory:
        paths = []
        versions = {}
        for label, ref in (("ours", ours), ("base", base), ("upstream", upstream)):
            text, values = normalize(git("show", ref + ":docker-compose.yml"))
            if label == "ours":
                versions = values
            path = pathlib.Path(directory) / label
            path.write_text(text, encoding="utf-8")
            paths.append(str(path))
        result = subprocess.run(["git", "merge-file", "-p", *paths], capture_output=True, text=True)
        if result.returncode:
            print("::error::Compose conflict outside image defaults; manual resolution required.")
            print(result.stdout if result.returncode < 128 else result.stderr)
            sys.exit(1)
        text = result.stdout
        for key, version in versions.items():
            token = "__FORK_PIN_" + key + "__"
            if text.count(token) != 1:
                raise ValueError(f"Version placeholder lost or duplicated: {key}")
            text = text.replace(token, version)
        pathlib.Path("docker-compose.yml").write_text(text, encoding="utf-8")

if __name__ == "__main__":
    main()
