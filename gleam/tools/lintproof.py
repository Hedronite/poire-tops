"""Hold each Gleam-POIRE counter-example to the compiler diagnostic that must report it.

Every package under gleam/fixtures/ carries a proof.toml naming the targets to build
and, optionally, a program to run. Markers in its sources name the diagnostics:

    // want-below: <title>                  a warning on the next line, every target
    // want-below javascript: <title>       ... on that target only
    // want-error-below: <title>            an error on the next line
    // want-error-below erlang: <title>     ... on that target only

For each target, the build must report exactly the marked diagnostics:

- when errors are marked, the build must fail with exactly those errors (warnings are
  then left aside, since a failed import leaves unused-import noise behind);
- otherwise the build must pass with exactly the marked warnings, so a file with no
  marker proves the compiler says nothing about it.

A [run.<target>] table runs `gleam run` and checks its exit code and output.

The fixtures are never run through `gleam format`: it would cure some of them
(it drops a redundant function capture), and they must stay sick.

Usage: python3 -I gleam/tools/lintproof.py [gleam/fixtures]
"""

import collections
import pathlib
import re
import shutil
import subprocess
import sys
import tomllib

MARKER = re.compile(r"^\s*// want(-error)?-below(?: (erlang|javascript))?: (.+?)\s*$")
HEADING = re.compile(r"^(warning|error): (.+?)\s*$")
LOCATION = re.compile(r"┌─ (?:.*/)?(src/\S+?):(\d+):\d+")


def expected(package: pathlib.Path, target: str) -> collections.Counter:
    found = collections.Counter()
    for path in sorted((package / "src").rglob("*.gleam")):
        rel = path.relative_to(package).as_posix()
        for number, line in enumerate(path.read_text().splitlines(), start=1):
            match = MARKER.match(line)
            if match and match.group(2) in (None, target):
                kind = "error" if match.group(1) else "warning"
                found[(kind, match.group(3), rel, number + 1)] += 1
    return found


def reported(output: str) -> collections.Counter:
    found = collections.Counter()
    lines = output.splitlines()
    for index, line in enumerate(lines):
        heading = HEADING.match(line)
        if not heading:
            continue
        for following in lines[index + 1 : index + 4]:
            location = LOCATION.search(following)
            if location:
                key = (heading.group(1), heading.group(2), location.group(1), int(location.group(2)))
                found[key] += 1
                break
    return found


def gleam(package: pathlib.Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["gleam", *args],
        cwd=package,
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
    )


def only(kind: str, counter: collections.Counter) -> collections.Counter:
    return collections.Counter({key: n for key, n in counter.items() if key[0] == kind})


def describe(counter: collections.Counter) -> str:
    return "\n".join(f"      {k} {t!r} at {f}:{n}" for (k, t, f, n) in sorted(counter.elements()))


def prove(package: pathlib.Path) -> list[str]:
    proof = tomllib.loads((package / "proof.toml").read_text())
    name_in_toml = tomllib.loads((package / "gleam.toml").read_text())["name"]
    failures = []
    for target in proof["targets"]:
        want = expected(package, target)
        # A cached module does not repeat every warning (the transitive-import
        # warning is one it drops), so each run builds the package afresh.
        shutil.rmtree(package / "build" / "dev" / target / name_in_toml, ignore_errors=True)
        build = gleam(package, "build", "--target", target)
        got = reported(build.stdout + build.stderr)
        want_errors = only("error", want)
        if want_errors:
            ok = build.returncode != 0 and only("error", got) == want_errors
            compared_want, compared_got = want_errors, only("error", got)
        else:
            ok = build.returncode == 0 and got == want
            compared_want, compared_got = want, got
        name = f"{package.name} ({target})"
        if ok:
            print(f"  pass  {name}: {sum(compared_want.values())} diagnostics, as marked")
        else:
            missing = compared_want - compared_got
            extra = compared_got - compared_want
            failures.append(name)
            print(f"  FAIL  {name}: build exit {build.returncode}")
            if missing:
                print("    marked but not reported:\n" + describe(missing))
            if extra:
                print("    reported but not marked:\n" + describe(extra))
            if not missing and not extra:
                print("    the build's exit code is wrong for what is marked")
        rule = proof.get("run", {}).get(target)
        if rule:
            run = gleam(package, "run", "--target", target)
            output = run.stdout + run.stderr
            exit_ok = (run.returncode == 0) == (rule["exit"] == 0)
            if exit_ok and rule["contains"] in output:
                print(f"  pass  {name} run: exit {run.returncode}, printed {rule['contains']!r}")
            else:
                failures.append(f"{name} run")
                print(f"  FAIL  {name} run: exit {run.returncode}, wanted exit {rule['exit']} "
                      f"and {rule['contains']!r}")
    return failures


def main() -> int:
    root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "gleam/fixtures")
    packages = sorted(p.parent for p in root.glob("*/proof.toml"))
    if not packages:
        print(f"no fixture packages under {root}")
        return 1
    failures = [failure for package in packages for failure in prove(package)]
    print(f"lint proof: {len(packages)} packages, {len(failures)} failures")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
