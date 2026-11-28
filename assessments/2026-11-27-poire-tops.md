---
title: "POIRE and TOPS: assessment of the first POIRE sketches (2026-11-27)"
type: foundry-doc
status: filed
domain: foundry
created: "2026-11-27"
updated: "2026-11-27"
owner: halo-pm
author: "Claude Code"
tags: [poire, poire-tops, rust-tops, go-tops, web-tops, gleam, assessment]
---

# POIRE and TOPS: assessment of the first sketches

The project owner asked on 2026-11-27 whether the four POIRE sketches (Rust, Go, TypeScript, Gleam) show what TOPS is for more clearly than the TOPS canon does, and whether they give the kits the frame they need. This note answers that, maps every failure mode in the sketches against current TOPS canon, and lists every defect found in the sketches' examples so the next versions can rebuild them.

**What was read.** The four sketches as dropped on 2026-11-27, kept unchanged in `drafts/0.1.0/`. TOPS canon read from GitHub `main` the same day: Rust-TOPS `PROTOCOL.md` 1.5.0 and `laws/NAMES` (H-01 to H-53), Go-TOPS `GO_TOPS.md` 0.4.7, Web-TOPS `WEB_TOPS.md` 0.3.0. Also the three roadmaps of 2026-11-17, the TOPS decisions of 2026-11-17, the `rust-tops-style` catalog (BeautifulRust v1.5.0 distill), the `rust-tops-style` writer-seat assessment of 2026-11-27, the Bezel lifecycle assessment of 2026-11-26 and Datum Habitus 3.0.0.

**How the flags were checked.** Each flag in §4 carries one of three marks. *Run* means the example or a minimal copy of it was compiled or executed on an aarch64 macOS machine (rustc with edition 2024, go1.27.3, TypeScript 6.0.3, Node), and the output is quoted. *Law* means a TOPS law or protocol rule refuses it, cited by id. *Read* means the defect follows from the code and the language rules without running it. Gleam had no toolchain on that machine, so every Gleam flag is *Read*. *Verify* marks a version claim that falls after what the author can confirm; check it against the release notes at pin time, as the Go build suite already requires.

## Verdict

1. **POIRE and TOPS answer different questions.** TOPS asks how we know a change is correct, dense and fast. POIRE asks what healthy code looks like in a language, and how agents make it sick. Go-TOPS and Web-TOPS both name "not a style guide" as a non-goal (§1.2 in each). Rust-TOPS reaches into craft only through the §5.4 density rules and the experimental `rust-tops-style` skill. POIRE covers the ground TOPS left open on purpose.

2. **The sketches carry diagnosis and cure. Prognosis is what TOPS already does.** Part I of each sketch diagnoses (the failure modes). Part II prescribes (the pillars and their patterns). None of them predicts. TOPS does: CRAP is *change risk*, a forecast of where the next defect will land; a surviving mutant is a bug the suite would let through tomorrow; the ratchet is a trend line. Put the two together and the medical cycle closes. That union is POIRE-TOPS ([POIRE-TOPS](../POIRE-TOPS.md)).

3. **POIRE has no evidence pillar.** No letter of P-O-I-R-E covers oracle-first tests, mutation, coverage or properties. Code shaped to POIRE without TOPS behind it looks healthy and is unexamined.

4. **The acronym order is not the order of precedence.** P-O-I-R-E reads performance first. TOPS says the reverse: "correct before fast" (Go build suite, principle 4), "performance is measured, not claimed" (Rust A7), algorithm before layout before codegen (Rust §12.1). Read as defaults, the sketches' P and O sections produce a new kind of slop: arenas, `SmallVec`, pooled buffers and inner-function shims where no profile asked for them. Rust A6 ("density is not golf") and §5.4 rules 9 and 10 exist to stop exactly that. The right aim is harmony, defined in §5.

5. **The sketches are first drafts.** Their failure-mode catalogs are the most useful thing in them. Their examples are not fit to copy: §4 lists 32 flags, 11 of them confirmed by running the code or against a law. Two showcase examples break the very pillar they illustrate: the soundness example leaks timing (R4), and the stack example escapes to the heap (G1). When a sketch and a TOPS law disagree, the law wins, and the disagreement becomes a task: write the sanctioned form.

6. **Rust gains the most.** Go-TOPS and Web-TOPS already enforce most of their sketches' Part I, because their law catalogs were harvested from the same hazards. Rust-TOPS's 53 laws are mostly about gate honesty (`missing_tool_not_green`, `lock_honesty`, `ci_matrix_matches_class`) and say little about how the code itself is shaped. Rust-POIRE fills the widest gap.

## 1. What each one is

| | POIRE | TOPS |
|---|---|---|
| Question | What does healthy code look like here, and how do agents make it sick? | Is this change proven correct, dense and fast? |
| Unit | A condition (a named failure mode) and its cure | A layer, a law, a verdict |
| Authority | Doctrine and judgment | The gate: `refuse` fails, `not-evaluated` never passes |
| Strongest at | Writing: steering a first draft | Checking: refusing a bad merge, forecasting risk |
| Blind to | Whether the code was proven | Whether the code is well made, beyond what a reader can see |

The two fit together like a physician's knowledge and a laboratory. The physician knows what health looks like and what each illness does. The lab proves which illness is present and how far it has gone. Neither replaces the other.

## 2. Health and lifecycle

Two axes from the existing work organize everything else. Both go into POIRE-TOPS as its foundation.

The **lifecycle** axis (when) comes from the Bezel assessment of 2026-11-26: Before the code is written (contracts, Lean core specs, goal-packs), During (Bezel skills, Phantom queries, fast readers on the diff), After (the TOPS gate, the ratchet, Kani and fuzz at boundaries).

The **health** axis (what kind of act) is the owner's: preventive, diagnostic, prognostic, curative. Mapped onto what exists today:

| Act | Owned today by | Gap |
|---|---|---|
| Preventive | Lean core specs (Before), types and contracts, `AGENTS.md` standing orders | No POIRE guidance loaded into the writer seat in a usable form; `rust-tops-style` cannot steer a draft (2026-11-27 dogfood) |
| Diagnostic | Compiler, Clippy, golangci-lint, ESLint, the law layers, Phantom structural lints (drafted) | Many sketch conditions have no detector (§3) |
| Prognostic | CRAP, mutation survivors, coverage of error arms, ratchet baselines, Phantom `diff-impact` and co-change | Not named as prognosis anywhere; the sketches lack it entirely |
| Curative | Agent fixes on red gates; burn-down slices (Rust 2.5, 2.6) | No condition-to-cure catalog; cures are improvised per seat |

## 3. Coverage: every sketch failure mode against TOPS

Columns: the sketch's own numbering; what TOPS judges or requires today; what the roadmaps of 2026-11-17 add; what is left and who should own it. "Guidance" means no mechanical detector is plausible, so the condition lives in POIRE and Bezel only.

### 3.1 Rust (Rust-TOPS 1.5.0)

| # | Failure mode | TOPS today | Projected | Left open |
|---|---|---|---|---|
| 1 | Greedy patching: defensive `.clone()`, `Rc<RefCell>` / `Arc<Mutex>` sprawl, self-referential structs | §5.4 rules 4 and 7 (review only); `redundant_clone`, `cloned_instead_of_copied` as §5.2 cherry-picks; style OWN-1 (`redundant_clone`), OWN-2 (judgment) | Roadmap 2.4: `tops-strict` ships in `init` under ratchet; BeautifulRust's `clone_on_ref_ptr` | Clone inside a loop and `RefCell` sprawl: Bezel trigger on the diff. Self-referential structs: guidance |
| 2 | Split-borrow blindness across method boundaries | None | None | Guidance |
| 3 | Async: non-`Send` guards across `.await`, executor starvation, `select!` cancellation | `await_holding_lock` (Clippy `suspicious`, denied by §5.2; style CONC-1, CONC-2); §5.4 rule 12; loom for `concurrency-runtime` | 4.6: `concurrency-runtime` profile | Blocking calls inside `async fn`: a Phantom call-path query (async fn reaches `std::fs`, `std::thread::sleep`, a sync client). `select!` cancellation: guidance plus a test pattern |
| 4 | Edition drift and ecosystem churn | H-24, H-49 (MSRV); Clippy defaults | None | No modernize step like `go fix`. Candidate: named Clippy lints chosen per edition, plus `cargo fix --edition` on upgrades |
| 5 | Trait cascades, variance, HRTB | §5.4 rules 9, 10 (no single-impl trait; generics only when they remove a branch) | None | Phantom: trait with exactly one impl. The rest is guidance |
| 6 | Macro opacity and `#[cfg]` blind spots | H-05, H-45, H-48; §5.4 rule 11; §6.6 compile-fail | None | Covered. TOPS is ahead of the sketch here |
| 7 | Unsound `unsafe`, aliasing, unwind safety | A8; §11.2 Miri; Kani; `undocumented_unsafe_blocks`, `multiple_unsafe_ops_per_block` | 4.4: Miri inside the gate; Kani per the Bezel assessment | Unwind safety in custom collections: guidance plus a panic-in-closure test pattern |
| 8 | Compile latency and context thrashing | One gate, `report.json` | 4.1: speed budget | Bezel: `--message-format=short` and targeted test runs |

### 3.2 Go (Go-TOPS 0.4.7)

| # | Failure mode | TOPS today | Projected | Left open |
|---|---|---|---|---|
| 1 | Goroutine leaks, unbounded fan-out, broken context | G-01, G-05, G-09, G-42; G-15, G-16, G-17 (G-16, G-17 judged at v0.1) | M5, M6: leak laws, `goleak` / `synctest` layers | Unbounded fan-out (goroutine per item, no limit): no law. Candidate analyzer |
| 2 | Races and `sync` misuse | G-02, G-06, G-07; `-race` in the single test run | None | Covered |
| 3 | Typed-nil interfaces, zero-value blindness | None | None | Candidate analyzer for returning a typed-nil pointer as `error`. Zero-value design: guidance |
| 4 | Slice aliasing, backing-array pinning | None | None | Guidance plus property tests on any function that returns an internal slice |
| 5 | Transplanted OOP, producer-side interfaces | Non-goal (style) | None | Phantom: an interface whose only implementation lives in the same package |
| 6 | Heap escapes, boxing | G-32 (`b.Loop`, allocs reported) | M6: benchstat, pprof budgets | Escapes judged only on declared hot paths, by diffing `-gcflags=-m` output |
| 7 | Error pathologies: `:=` shadowing, `%v` erasure, log-and-return, dropped `Close` on writes | G-11, G-12 (blank assigns and `_ = f.Close()` fail); written-file `Close` by review | None | Shadowing: `govet shadow` is not in the law pass. Log-and-return: no detector |
| 8 | Version lag | G-33 (language floor and toolchain); suite §4.4 `go fix` | None | `go fix ./...` producing no diff is a cheap law candidate |

### 3.3 TypeScript (Web-TOPS 0.3.0)

| # | Failure mode | TOPS today | Projected | Left open |
|---|---|---|---|---|
| 1 | Type laundering: `as T`, `any`, `!` | W-01, W-02, W-06 | None | Covered. W-02 forbids `as` outright, stricter than the sketch |
| 2 | Unchecked indexing, unsound variance, open objects | W-04 (`noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`) | None | Method bivariance: `@typescript-eslint/method-signature-style` is not in the catalog. Excess-property leaks: guidance |
| 3 | Type-level gymnastics, TS2589 | W-09 (no unnecessary type parameters; conditional chains at most 2 deep) | M3 | Covered |
| 4 | Erasable syntax and the toolchain split | W-04, W-05, W-15 | None | Covered |
| 5 | Floating promises, async `forEach`, waterfalls | W-11, W-12 | None | `AbortSignal` propagation: no detector |
| 6 | V8 shape instability, O(n²) spreads | None. W-29 budgets bytes, not runtime | None | Accumulator spread inside `reduce` is lintable: candidate custom rule. Shape stability: guidance |
| 7 | Widening, lost narrowing across closures | W-08 `satisfies` (attested) | None | The sketch's closure claim is partly outdated (flag T8) |
| 8 | Barrel files, circular live bindings | W-16 (cycles), W-48 (unused, `knip`, to be built) | M3: `knip` | No barrel law. Phantom can find `index.ts` files that only re-export |

### 3.4 Gleam (no TOPS kit)

No Gleam exists in Hedronite repos (Datum Habitus 3.0.0, §12). The compiler covers part of the sketch on its own: deprecation warnings (#1), unused and unreachable code, `todo` and `echo` leftovers, under `--warnings-as-errors`.

| # | Failure mode | Compiler today | Left open |
|---|---|---|---|
| 1 | Post-1.0 stdlib and API drift | Deprecation warnings | Removed modules that no longer resolve fail the build; nothing else needed |
| 2 | Misreading `use` scope | None | Guidance and exemplars |
| 3 | Typed OTP traps: builder API, `process.new_name` per call, unsupervised actors | None | Lint candidates: `new_name` outside startup; `actor.start` outside a supervisor child spec |
| 4 | `@external` FFI laundering, dual-target drift | Missing target implementation fails that target's build | Decode-at-the-boundary for every `@external`: candidate law |
| 5 | Fighting the absence of traits | None | Guidance |
| 6 | O(n²) lists and string copies | None | `list.append` inside a recursive function: candidate lint |
| 7 | `let assert` on user input | None | `let assert` outside `main` and tests: candidate lint |
| 8 | `pub type` where `pub opaque type` was meant | None | Judgment; a Phantom query can list constructors used outside their module |

## 4. Flags in the examples

Every flag says where, what is wrong, how it was checked, and what the next version's example must do instead.

### 4.1 Rust-POIRE

| # | Where | Defect | Check | v2 must |
|---|---|---|---|---|
| R1 | P, `TreeArena` | `NodeId(u32)` makes each `Option<NodeId>` 8 bytes, so a `Node` is 28 bytes. The O section a page later prescribes `NonZeroU32`, which gives 4 and 16. The example breaks its own sibling pillar | Run: `Option<NodeId>=8 Option<NzId>=4 Node=28 NzNode=16` | Use `NonZeroU32` (offset by one) or say why not |
| R2 | P, `total_weight` | "SIMD-ready" is false. LLVM does not vectorize an `f32` sum without permission to reassociate, and the weights sit at a 28-byte stride inside an array of structs | Run: `-O` assembly for `w.iter().sum::<f32>()` on aarch64 shows 21 scalar `fadd`, 0 vector | Claim cache locality only, or show an integer sum or explicit lanes, with a Callgrind count |
| R3 | P, `insert` | `self.nodes[p.0 as usize]` panics on a `NodeId` from another arena or a stale one; `as` cast where `usize::try_from` or a documented invariant belongs | Read | State the arena-scoped id contract, or use a generational arena |
| R4 | R, `verify_hmac` | Compares MACs with `==`, which leaks timing. Breaks H-17 `constant_time_tag_cmp`, in the example meant to show soundness | Law | Constant-time compare (`subtle` or the MAC crate's `verify`) |
| R5 | R, `verify_hmac` | `compute_mac: fn(&[u8]) -> [u8; 32]` takes no key, so it is a hash, or the key is global. Error type `&'static str` contradicts I §4's own advice (`thiserror` enums) | Read | Keyed MAC, typed error enum |
| R6 | Part I #3, lock-scoping snippet | `{ let val = lock.lock().unwrap().get(); }` keeps a borrow of a guard dropped at the brace, and `.get()` has no key. It does not compile | Read | Copy or clone the value out inside the scope, then `.await` |
| R7 | Part III lint table | `expect_used = "warn"`. Rust-TOPS §5.4 rule 8 and the tops-strict plan deny `expect` in libraries unless an `#[expect(..., reason)]` says why. The numbered list also breaks (2, 5, 6, 7) | Law | Use the tops-strict table; the doc cites it, does not restate it |
| R8 | O, `load_manifest` | Calls the pattern "polymorphization", which names an experimental rustc optimization, not this idiom. `#[inline]` on a generic function adds nothing | Read | Call it the non-generic inner function; drop `#[inline]` |
| R9 | R §2 | "Prefer actors over shared locks" stated as a default. Tokio's own guidance prefers `std::sync::Mutex` for short critical sections that never cross `.await` | Read | Give the rule its condition: actors when state outlives a request or ordering matters |
| R10 | Preface | The "lexical note" claims an OED entry from 1801. Unchecked, and doctrine does not need it | Verify | Cut from all four; keep one line on the name in POIRE-TOPS |
| R11 | O §2 | Groups `Arc<str>` with `Box<[T]>` as "two words, saving 33% metadata". True for `Box<[T]>` against `Vec<T>`. For `Arc` it runs the other way: `Arc<str>` is a 16-byte wide handle and `Arc<String>` an 8-byte thin one. What `Arc<str>` saves is one allocation and one pointer hop per read, not size | Run: exemplar size tests, `Name` (an `Arc<str>`) = 16, `Arc<String>` = 8 (added 2026-11-27 while building Rust-POIRE 0.2) | State each saving separately |

Version claims checked and correct: edition 2024 in 1.85, `get_disjoint_mut` in 1.86, let chains in 1.88, `AsyncFn` in 1.85, async-std discontinued, axum 0.8 dropping `async_trait`.

### 4.2 Go-POIRE

| # | Where | Defect | Check | v2 must |
|---|---|---|---|---|
| G1 | P, `FormatLine` | "Formats small events entirely on the stack" is false. Returning a slice that aliases `scratch` makes `scratch` escape | Run: go1.27.3 `-gcflags=-m`: `moved to heap: scratch` | Append-style API: the caller owns `dst` (`func (e Event) AppendLine(dst []byte) []byte`) |
| G2 | Part III config | Comment says enabling `govet` turns on `shadow`, `waitgroup`, `hostport`, `nilness`, `fieldalignment`. `shadow` and `fieldalignment` need explicit settings. Also conflicts with ruling G1 of 2026-11-17: law linters run in the kit's own embedded pass | Read, Law | Point at the Go-TOPS law pass; list only style extras |
| G3 | Part III config | Describes `nilerr` as catching typed-nil patterns. It catches returning nil while `err != nil`, and the reverse. Typed-nil has no linter in that config | Read | Name the gap honestly (§3.2 row 3) |
| G4 | O §1 | `[]OrderLine` gives noscan spans only if `OrderLine` holds no pointers. A struct with a `string` field is still scanned | Read | State the condition |
| G5 | R, `FetchFirst` | `defer wg.Wait()` holds the winner's return until every probe sees cancellation. Correct when probes honor `ctx`; a latency cliff when one does not. The comment muddles this | Read | Keep the pattern; state the contract on `probe` |
| G6 | P §2, O §1 | Unverified specifics: Go 1.27 "size-specialized allocator, up to 30% faster under 80 bytes"; `httptest.NewTestServer`; `goroutineleak` profile GA; `go fix` analyzer names `atomictypes`, `slicesbackward`, `embedlit`, `unsafefuncs` | Verify | Pin each to a release note or cut |

The `synctest` test and the struct-padding arithmetic (32 to 24 bytes) are correct.

### 4.3 TS-POIRE

| # | Where | Defect | Check | v2 must |
|---|---|---|---|---|
| T1 | P, `normalizeTopAnomalies` | `droppedCount` is counted by a side effect inside a lazy `.filter()` ahead of `.take(limit)`. Iteration stops at the limit, so drops after it are never counted. A side effect inside a combinator also contradicts the E pillar | Run: Node, 5 rows with 3 invalid, `take(1)`: `accepted 1 dropped 0` | Count in one explicit loop, or redefine the field as "dropped among examined" |
| T2 | same | `tenantId: entry.tenant as string` with the comment "safe: narrowed in preceding filter". A filter that is not a type predicate narrows nothing. This is the laundering Part I warns against, and W-02 refuses it | Law | Parse each row into `MetricSample \| null`, or filter with a predicate |
| T3 | same | `errorCode: entry.err ?? undefined` is a no-op | Read | Drop it; the explicit `undefined` property is what keeps the shape |
| T4 | R, `parseTenantId` | `raw as TenantId` is refused by W-02 (`assertionStyle: "never"`). The sketch's sanctioned brand constructor is illegal under Web-TOPS | Law | Web-TOPS needs a sanctioned brand form (schema `.brand()`, or one acknowledged constructor module). Open item for the Web-TOPS PM |
| T5 | R, `fetchMemberRoles` | `SELECT role` returns row objects, so `rows.filter((r): r is string => typeof r === "string")` returns `[]`. A hand-written type guard is W-03 territory | Read | Decode rows with a schema |
| T6 | Part III `tsconfig.json` | Fails to load: `isolatedDeclarations` needs `declaration` or `composite`. `rewriteRelativeImportExtensions` does nothing under `noEmit`. Omits `isolatedModules` from the W-04 set | Run: TS 6.0.3, `error TS5069`. (TS 7.0.2 did not run on that machine: its native darwin-arm64 package is missing from the cache) | Copy W-04's flag set; check the file with the kit |
| T7 | O, `JobStatus` | Called "frozen objects". `as const` is type-level; nothing is frozen at run time | Read | Say read-only type; add `Object.freeze` only if a run-time guarantee is wanted |
| T8 | Part I #7 | Closure narrowing claim is partly outdated: since TS 5.4, narrowing holds inside closures created after the last assignment | Read | Restate for `let` reassigned after the closure |
| T9 | Part I #4 | Unverified: Node 26 removing `--experimental-transform-types`; TS 6 defaulting `types` to `[]`; TS 7 programmatic API deferred | Verify | Pin or cut |

The discriminated union with `assertNever`, the `satisfies` table and the `as const` enum replacement are correct.

### 4.4 Gleam-POIRE

| # | Where | Defect | Check | v2 must |
|---|---|---|---|---|
| L1 | P, `decode_loop` | A truncated version-1 header (`<<1, 0>>`) falls through to `<<version:size(8), _:bytes>>` and returns `UnsupportedVersion(1)`. `TruncatedHeader` is reachable only for input that is not byte-aligned | Read | Match a short version-1 header before the version arm; add the cases to a table test |
| L2 | P, `encode_batch` | Writes `len:size(16)` and `channel:size(16)` with no bounds check. A payload over 65,535 bytes truncates its length and decode no longer roundtrips. In Rust, H-15 `roundtrip_property` would require the property that catches this | Read | Return a `Result` on oversized frames; state the roundtrip property |
| L3 | I, `parse_transfer` | Decodes into and returns the same `pub type TransferRequest`, so any caller can build one with negative cents. Contradicts R §1 (opaque smart constructors) | Read | Separate the raw decoded record from an opaque validated type |
| L4 | R, rate meter | "Callers never break" overstates supervision: a restart loses every count, because the state lived in the crashed process. `get_hits` panics on a 100 ms timeout. What a `send` to the name does during the restart window is unstated | Read, Verify | Say it: supervision restores the process, not its state |
| L5 | O §1 | `bit_array.concat` offered as the way to copy a sub-binary off a large parent. Not shown to copy; Erlang's `binary:copy/1` is the guaranteed copy | Verify | Cite the stdlib behaviour or use an FFI to `binary:copy` |
| L6 | Part I #1, #4; Part II O §4 | Unverified dates and versions: Gleam 1.19 (October 2026), `gleam_stdlib` 1.0 (April 2026), the `_` pipe-capture deprecation in 1.18, `compile-package --no-dev` in 1.19, `export escript` in 1.17, oversized-`Int` warnings in 1.16 | Verify | Pin each to a changelog entry |

The supervised child spec, the startup-minted `process.Name`, and the `use` decoder pipeline are sound in shape.

### 4.5 Across all four

- Each sketch's Part III restates lint configuration that a TOPS kit already owns, and gets it subtly different (R7, G2, T6). The next versions point at the kit's config and keep only the guidance.
- No exemplar was ever compiled. That single fact explains most of §4. The rule for v2 follows: every exemplar lives in a checked fixture and passes its language's gate before the doc cites it (POIRE-TOPS §8).

## 5. Precedence and harmony

Maximizing all five pillars at once is incoherent: P and O pull against E, and pulled hard they pull against R. The sketches never say which pillar wins a conflict. TOPS already answers it, and the answer becomes POIRE's precedence: **R, then I, then E, then O, then P.** O before P mirrors Rust-TOPS §12.1 (algorithm, then allocations and layout, then codegen).

Each pillar fails in two directions. Deficiency is the pillar missing (a quadratic loop, a laundered cast). Excess is the pillar overdone (typestate for a two-state flag, an arena where a `Vec<String>` was fine). Deficiency is always a condition to cure. Excess in O or P is a condition unless a measurement on a declared hot path justifies it. Code is **in harmony** when no pillar is deficient and none is in excess. POIRE-TOPS §3 sets this out in full.

## 6. Fitting POIRE onto Bezel and Phantom

- **Bezel** carries prevention and cure into the writer seat. Each condition gets a trigger on the tokens of the diff (`.clone()` inside a loop, `Rc<RefCell`, `as unknown as`, a bare `go func`, `let assert` in a handler) and a pointer to its cure. This needs the writer mode that the `rust-tops-style` writer-seat assessment of 2026-11-27 found missing: `--base` crashes, and a full-crate run returns 286 findings. Fix those four asks first, or POIRE has no way into the seat.
- **Phantom** carries the structural half of diagnosis and most of prognosis. Candidate queries beside the cycles, tangles and layout checks in Phantom's structural-lints spec (draft): a trait or interface with exactly one implementation; a Go interface defined beside its only implementation; an `async fn` whose call paths reach a blocking call; `index.ts` files that only re-export; `util` and `common` modules with high fan-in from unrelated domains; Gleam constructors used outside their module. `diff-impact` and co-change counts are prognosis already.
- **TOPS** keeps the gate. A condition crosses into a kit as a law only with a detector and a fixture, under the existing honesty model.

## 7. Gleam

Every TOPS kit so far was harvested from real adopters. A Gleam-TOPS written before any Gleam exists would be the first one built from imagination. Write Gleam-POIRE first; hold Gleam-TOPS until Pendant's live core or the AgentRun supervisor gets its GO and real code exists to gate.

## 8. Recommendations

1. Adopt POIRE-TOPS as the frame: POIRE describes health, TOPS enforces it. Draft 0.1.0 is filed beside this note.
2. Rebuild the series one language at a time, Rust first, on the POIRE-TOPS template: diagnosis, prognosis, cure, prevention and enforcement, with checked exemplars.
3. Give every condition an id and a record (POIRE-TOPS §6). Map each to a detector or mark it guidance.
4. Route the TOPS-side findings to their PMs as dated notes, not protocol edits: Web-TOPS needs a sanctioned brand form (T4); Go-TOPS has candidate laws for unbounded fan-out, typed-nil and `go fix` drift; Rust-TOPS needs the writer mode in roadmap 1.8a before POIRE can reach the seat.
5. Hand the Phantom candidate queries in §6 to the Phantom PM with the structural-lints spec once W17 lands.

Filed 2026-11-27 by Claude Code, for the project owner. Read §4 before writing any v2 exemplar.
