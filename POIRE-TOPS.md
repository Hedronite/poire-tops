---
title: "POIRE-TOPS"
subtitle: "Describe healthy code with POIRE. Enforce it with TOPS."
type: foundry-doc
status: draft
version: 0.1.1
domain: foundry
created: "2026-11-27"
updated: "2026-11-28"
owner: "Hedronite"
author: "Claude Code, at the owner's direction, 2026-11-27"
acceptance: human
tags: [poire, poire-tops, tops, doctrine-draft, bezel, phantom]
---

# POIRE-TOPS

*Describe health with POIRE. Enforce it with TOPS.*

## 0. The claim

Healthy code is described by its POIRE and enforced by its TOPS.

POIRE names what health looks like in a language and the conditions that make code sick, most of all code an agent wrote. TOPS proves which conditions are present, forecasts where the next ones will form, and refuses a merge that carries them. Each half fails alone. A description nobody checks drifts into folklore. A check that does not know what health looks like guards only what it happened to think of.

This is draft 0.1.1, awaiting the owner's acceptance. Once accepted, the language POIRE documents and the TOPS kits conform to it. Its home is [Hedronite/poire-tops](https://github.com/Hedronite/poire-tops), the hub that links to every TOPS kit. It is not part of Datum Habitus. Whether it enters the doctrine, through its publishing review, is decided after Rust-POIRE 0.2 has tested it (§11).

## 1. Names

- **POIRE** (*pwahr*). Performant, Optimal, Idiomatic, Refined, Elegant. The name was chosen because it is a word: *poire* is French for pear. It is an acronym and a mnemonic, not a ranking. The order of its letters says nothing about which pillar matters more; §3 sets precedence on its own terms.
- **TOPS.** The Testing and Optimization Protocol Suite: `rust-tops`, `go-tops`, `web-tops`, `nix-tops`, and later `gleam-tops`. Each kit is a spec, a schema, class profiles and a gate.
- **Condition.** A named, recurring way code in a language becomes unhealthy. Defensive `.clone()` inside a loop is a condition. So is a goroutine with no owner.
- **Cure.** The change that removes a condition, together with the evidence that it is gone.
- **Harmony.** The state in which no pillar is missing and none is overdone (§3).

## 2. The five pillars

Each pillar asks one question of the code. Each can fail in two directions: **deficiency**, where the pillar is missing, and **excess**, where it is overdone. The first POIRE sketches described only deficiency. Excess is the half agents fall into once they have been told what good looks like.

| Pillar | The question | Deficiency looks like | Excess looks like | TOPS sees it through |
|---|---|---|---|---|
| **R** Refined | Can the code reach a state it must not? | A cast that silences the checker; a task, goroutine, promise or actor with no owner; untrusted input used before it is parsed; `unsafe` with no stated contract | Type machinery beyond the domain: typestate for a two-state flag, conditional types five deep, walls of higher-ranked bounds | Law layers (H-17; G-01 to G-20; W-01 to W-14), Miri, Kani, fuzz, properties |
| **I** Idiomatic | Does the code move with the language's grain, at the declared floor? | Another language's idiom carried in: Java service interfaces in Go, class trees in TypeScript, vtable records in Gleam; idioms older than the floor | Syntax newer than the declared floor; idiom golf | Language-floor laws (H-24, H-49, G-33), modernizers, lints |
| **E** Elegant | Is anything left that could be removed? | Arrow code, god-traits, `util` packages, an abstraction with one caller | Scars: code split or bent to satisfy a metric; density that hides cost | CRAP, Rust §5.4 density rules, the scar-guard, Phantom structure |
| **O** Optimal | Is the resource shape right: complexity, layout, bounds, bytes? | Quadratic accumulation, unbounded fan-out or reads, a small slice pinning a large buffer, a bloated bundle | Layout tricks and custom collections that no measurement asked for | Budgets (W-29), size tracking (Rust §12.6), bounded-I/O laws (H-18, G-20, W-12) |
| **P** Performant | Is the declared hot path fast, by measurement? | Allocation and copy churn on a hot path; blocking work on an event loop or executor | Pooling, `unsafe`, SIMD or hand-rolled caches off the hot path | Callgrind counts, benchstat, pprof budgets, page bytes |

**Refined** code cannot reach the states the domain forbids. Boundaries are parsed once into types that carry the proof. Every concurrent thing has an owner and an end. Every escape hatch has a written contract and a check that exercises it.

**Idiomatic** code uses the language's own vocabulary at the version the repository declares. A reader fluent in the language reads it without translating, and so do the language's tools.

**Elegant** code is the shortest honest statement of the domain. One name, one job. Small parts that compose. Control flow a reader can follow top to bottom in one pass. Rust-TOPS A6 already says it: density is not golf.

**Optimal** code has the right shape of cost: the right complexity class, bounded queues and fan-out, layouts that waste nothing on paths that matter, artifacts that ship only what is used.

**Performant** code is fast where speed was declared to matter, and the speed has a number beside it.

## 3. Harmony

The goal is harmonious POIRE. "Maximum POIRE" is retired as a phrase, because the five cannot all be maximized at once: P and O pull against E, and pulled hard enough they pull against R.

Hold the five as a swordsman holds the grip: not too tight, not too loose.

**Precedence: R, then I, then E, then O, then P.**

The reasoning runs in a chain. Fast code that reaches a forbidden state delivers the wrong answer sooner, so Refined comes first. Code that moves against the language's grain is misread by every human and every tool that touches it, and misread code cannot be kept correct, so Idiomatic comes second. Elegance comes third, because what can be removed should be removed before anyone tunes what remains. Optimal precedes Performant for the reason Rust-TOPS §12.1 gives: the complexity class dwarfs the constant, so algorithm, then allocations and layout, then codegen.

Four rules apply the precedence:

1. **Cure every deficiency.** A quadratic loop is a condition whether or not anyone measured it.
2. **When two pillars conflict, the earlier one wins.**
3. **O and P beyond the cure of a deficiency need a warrant.** The warrant is a declared hot path or budget plus a measurement. A technique without its warrant is excess.
4. **Excess in R and E is judged in review.** Phantom structure and CRAP inform the judgment; they do not make it.

Code is **in harmony** when:

- the change opens no condition from the catalog;
- no pillar is deficient;
- no pillar is in excess;
- every O or P claim carries its measurement.

## 4. The four acts of health

Every tool and every document in POIRE-TOPS performs one of four acts.

1. **Preventive.** Keeps a condition from forming. Contracts and types written before the code; a Lean core spec for a pure decision core; the crate or package class and its hot paths declared before the edit (Rust H-10 `class_declared_before_edit`); the condition catalog loaded into the writer's seat.
2. **Diagnostic.** Finds a condition present now. The compiler, the lints, the law layers, Phantom's structural queries, a style reader run on the diff. Its output is a condition at a location.
3. **Prognostic.** Forecasts where a condition will form, or what harm one will do. CRAP is change risk by its own name. A surviving mutant is a bug the suite would let through tomorrow. Coverage of error arms, Phantom's `diff-impact` and co-change counts, and the ratchet's trend lines belong here too. Its output is a ranked risk, not a finding.
4. **Curative.** Removes the condition and proves it is gone. The cure comes from the language POIRE. The proof is a test that fails before and passes after, a law that now passes, or a measurement. A cure without proof is a guess.

The first POIRE sketches held diagnosis and cure. TOPS holds most of prognosis today. Prevention is the thinnest act and the cheapest one, so it gets the most attention in the next versions.

## 5. The lifecycle

The Bezel assessment of 2026-11-26 split the work into Before, During and After the code is written. Crossed with the four acts:

| | Preventive | Diagnostic | Prognostic | Curative |
|---|---|---|---|---|
| **Before** | Contracts and types; Lean core specs and their conformance corpus; the goal-pack; class and hot paths declared | Lean theorems reject a contradictory spec | Risk declared up front: class tightness, hot paths, untrusted boundaries named | The spec is revised while revision is still free |
| **During** | POIRE guidance and condition triggers delivered by Bezel | Compiler, lints and the style reader on the diff; `phantomq` structural queries | `phantomq diff-impact`, callers, co-change | The cure applied in the same edit and cited by condition id |
| **After** | The ratchet baseline holds what was gained | The TOPS gate: laws, lints, layers | CRAP, mutation, coverage trend, ratchet deltas | Burn-down slices, adopter PRs, expired exemptions forced closed |

A cell with no tool behind it is a gap. §7 says who fills each row.

## 6. The condition record

The condition record joins POIRE to TOPS. Every language POIRE is a catalog of them. Every TOPS law that guards code shape points back to one.

| Field | Holds |
|---|---|
| `id` | `RS-NN` (Rust), `GO-NN` (Go), `TS-NN` (TypeScript), `GL-NN` (Gleam); `PX-NN` for a condition common to all |
| `name` | A short name worth remembering |
| `pillar` | One of R, I, E, O, P, with `deficiency` or `excess` |
| `signs` | What it looks like in code: tokens, shapes, call patterns |
| `cause` | Why agents produce it: the local repair loop, the training prior, the permissive compiler |
| `prognosis` | What it becomes if left, and which TOPS signal forecasts it |
| `prevention` | What stops it Before or During |
| `detection` | Reader kind (`compiler`, `lint`, `law`, `phantom`, `probe`, `judgment`, `none`) and reference (`H-17`, `clippy::redundant_clone`, a `phantomq` query) |
| `cure` | The healthy form, as a checked exemplar |
| `evidence` | What proves the cure worked |
| `floor` | The toolchain, edition and library versions the record assumes |

A record whose detection is `none` is guidance. No report counts it as checked. This is the TOPS honesty model carried over: a layer that was not evaluated is never a pass, and a condition with no detector is never a clean bill.

### 6.1 The cross-language conditions

Ten conditions recur in every language the series covers. Each language catalog maps its own conditions onto these.

| id | Name | Pillar | One line |
|---|---|---|---|
| PX-01 | Laundering | R, deficiency | Silencing a checker instead of satisfying it: `as`, `any`, `!`, `unsafe` to dodge the borrow checker, `@external` with an assumed type, `let assert` on input |
| PX-02 | Orphan lifecycle | R, deficiency | A task, goroutine, promise, actor or handle with no owner and no end |
| PX-03 | Transplant | I, deficiency | Another language's idiom carried in: producer-side interfaces in Go, class trees in TypeScript, vtable records in Gleam, `Rc<RefCell>` graphs in Rust |
| PX-04 | Stale floor | I, deficiency | Idioms older than the declared language floor |
| PX-05 | Ceremony | E, deficiency | An abstraction with one caller: a single-impl trait or interface, a builder for one call site, a DI container, a barrel file |
| PX-06 | Scar | E, excess | Code split or bent to please a metric instead of the domain (the Rust scar-guard; H-38, H-44) |
| PX-07 | Quadratic accumulation | O, deficiency | Rebuilding the whole accumulator at each step: spread in `reduce`, `list.append` in recursion, clone-and-push |
| PX-08 | Unbounded | O, deficiency | Fan-out, reads, queues or mailboxes with no bound (H-18, G-20, W-12) |
| PX-09 | Speculative performance | O or P, excess | An O or P technique with no declared hot path and no measurement |
| PX-10 | Type theatre | R, excess | Type-level machinery beyond what the domain needs |

## 7. Who does what

| Owner | Holds | Acts it performs |
|---|---|---|
| Language POIRE documents | The condition catalog, the healthy forms, the checked exemplars | Preventive and curative knowledge |
| TOPS kits | Detectors, laws, layers, the gate, the ratchet | Diagnostic and prognostic, After |
| Bezel | POIRE delivered into the writer's seat: triggers keyed to the diff, pointers to cures | Preventive and curative, During |
| Phantom | Structure across languages: cycles, tangles, layout, single-implementation abstractions, blocking reach, `diff-impact` | Diagnostic and prognostic, During and After |
| Lean | Core specs and conformance corpora each kit replays | Preventive, Before |
| The owner, PMs, QA | The judgment rows and acceptance | All four, where no tool reaches |

Bezel's row depends on writer mode. The 2026-11-27 dogfood of `rust-tops-style` (the `rust-tops-style` writer-seat assessment of 2026-11-27) found the skill cannot steer a first draft yet. Its four asks come before any POIRE trigger can reach a seat.

## 8. Binding rules

1. **Law beats prose.** When a POIRE example and a TOPS law disagree, the law wins, and the disagreement becomes a task: write the sanctioned form, in the kit or in the doc.
2. **Exemplars are code.** Every exemplar lives in a fixture (a crate, module or package) that passes its language's TOPS gate at tier 0 or higher before any document cites it. Each counter-example lives in the same fixture, marked to fail, as Go-TOPS marks law fixtures with `// want` and BeautifulRust marks lint fixtures with `// expect:`. The document shows the code; the fixture proves it.
3. **A cure carries evidence.**
4. **O and P claims carry a measurement,** or are written as hypotheses and say so.
5. **Version claims carry a version and a source,** or a `[verify]` mark until someone checks them.
6. **A condition enters a kit as a law only with a detector and a fixture that proves the detector fires.**
7. **TOPS stays out of taste.** Only conditions with detectors cross into a kit. Judgment stays in POIRE, Bezel and review.
8. **Configuration has one owner.** A POIRE document cites the kit's compiler and lint configuration; it never restates it. Three of the four sketches restated it and got it wrong.

## 9. The shape of a language POIRE

Every 0.2 document in the series follows one shape, built on diagnosis, prognosis and cure.

0. **Front.** Pinned floors (toolchain, edition, key libraries), the TOPS kit version it maps to, the date.
1. **Diagnosis.** The language's conditions as records (§6), grouped by pillar, each mapped to its `PX` parent where it has one: signs and causes.
2. **Prognosis.** What each condition becomes if left, which TOPS signal forecasts it, and which classes or hot paths make it matter.
3. **Cure.** The five pillars in this language, in precedence order, each with checked exemplars and the counter-example each replaces.
4. **Prevention and enforcement.** Bezel triggers, Phantom queries, and the map from condition to law, lint or layer, or to `guidance`. Gaps go to the kit's PM as dated notes.
5. **Appendix.** The fixture path and what changed since the previous version.

The 2026-11-27 sketches are version 0.1.0 of each language document, by this numbering.

## 10. The series

Rust-POIRE 0.2 comes first, then Go, then TypeScript, then Gleam. Each is rebuilt from its sketch: keep what the assessment confirmed, rebuild every flagged example ([the 2026-11-27 assessment](assessments/2026-11-27-poire-tops.md) §4), add prognosis and excess, check every exemplar.

Gleam-POIRE can be written now. Gleam-TOPS waits until real Gleam code exists to gate; every kit so far was harvested from adopters, and Gleam has none yet.

## 11. Decisions and open items

Ruled by the owner, 2026-11-27 and 2026-11-28:

- **The name stays POIRE,** because it is a word. It is an acronym and a mnemonic, not a ranking (§1).
- **The id scheme is accepted:** `RS`, `GO`, `TS`, `GL`, `PX` (§6).
- **Checked exemplars live in the hub,** beside the documents that cite them: `rust/exemplars/`, `go/exemplars/`, `ts/exemplars/`, and `gleam/core`, `gleam/otp` and `gleam/fixtures`. Each language's TOPS kit gates its exemplars from a workflow of the hub's own (`.github/workflows/<language>.yml`), which installs or checks out the kit at a pinned commit, so the kit stays the gate and the owner of the configuration. Gleam's workflow is its gate alone until a Gleam-TOPS exists. Ruled 2026-11-28; the ruling of 2026-11-27 had put them in each kit under `poire/<language>/`. The directory is never `examples/`: `cargo-llvm-cov` leaves `examples/` out of its report by default, which hides an exemplar crate from the coverage floors and CRAP (Rust-POIRE 0.2, §0.2).
- **[Hedronite/poire-tops](https://github.com/Hedronite/poire-tops) is the hub and source of truth** for POIRE-TOPS and the language documents. It links out to each TOPS kit. It was seeded on 2026-11-27.

Still open:

1. The precedence R, I, E, O, P (§3). Rust-POIRE 0.2 applies it; it stands unless the owner rules otherwise.
2. Whether POIRE-TOPS enters Datum Habitus through its publishing review once Rust-POIRE 0.2 has tested the frame.
3. A machine form for the condition record, as Nickel contracts beside `goal-pack`, once the Rust catalog settles.
4. The kit PRs that first held the exemplars. With the exemplars in the hub, rust-tops#73 and go-tops#51 hold nothing the hub needs. web-tops#148 still carries kit fixes that stand on their own, and the hub's TS workflow pins the kit at its head until it merges (TS-POIRE 0.2, §4.3).

Draft 0.1.0 filed 2026-11-27 by Claude Code for the owner's acceptance; 0.1.1 the same day records the owner's rulings on the name, the ids, the exemplar home and the hub repository. Read §3 and §8 before writing any 0.2.
