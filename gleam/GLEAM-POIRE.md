---
title: "Gleam-POIRE"
subtitle: "Diagnosis, prognosis and cure for Gleam that agents write"
type: foundry-doc
status: draft
version: 0.2.0
supersedes: "Gleam-POIRE sketch, 0.1.0 (2026-11-27)"
domain: foundry
created: "2026-11-28"
updated: "2026-11-28"
owner: "Hedronite"
author: "Claude Code"
acceptance: human
tags: [poire, poire-tops, gleam, beam, otp]
---

# Gleam-POIRE 0.2

*Diagnosis, prognosis and cure for Gleam that agents write.*

Rust's compiler refuses too much for an agent's patience. Go's refuses too little. TypeScript's refuses what you let it, then vanishes. Gleam's refuses everything about types and almost nothing else. Its type system is sound: no null, no exceptions, no implicit conversion, every `case` exhaustive. An agent that gets a Gleam module to compile has a program that cannot confuse an `Int` with a `String`. It may still crash, leak atoms, lose state or give two answers to one input, because the faults that remain all come from outside the types.

Call this **the sound room with three doors**. Inside, the compiler sees everything. Faults come in by three doors only:

1. **The external.** `@external` binds a host function to a Gleam signature, and the compiler believes the signature without checking it.
2. **The process.** A `Name` may have no process behind it; a restart brings back the process and not its state; a mailbox has no bound.
3. **The other target.** The same module compiles to Erlang and to JavaScript, and the two do not always agree about numbers, recursion or which externals exist.

Most of the catalog below sits at one of the three doors. The rest are Gleam's own idioms, which agents trained on older Gleam, or on other languages, get wrong in ways the compiler mostly does report.

This document follows [POIRE-TOPS](../POIRE-TOPS.md): diagnosis, prognosis, cure, then prevention and enforcement. It rebuilds the 0.1.0 sketch, whose six example flags (L1 to L6 in [the 2026-11-27 assessment](../assessments/2026-11-27-poire-tops.md) §4.4) were marked *Read* because no Gleam toolchain had run them. Every one has now been run; §5.2 gives the resolution of each. Every code block below is copied by script from a package that builds with no warnings and passes its tests.

## 0. Front

### 0.1 Floors

| Item | Version | Source |
|---|---|---|
| Compiler | Gleam 1.19.2 (1.19.0 released 2026-10-05) | Gleam changelog `v1.19.md` |
| Erlang target | Erlang/OTP 29.1.2, ERTS 17.1.2 | the VM that ran the tests; the workflow pins the same |
| JavaScript target | Node 26 (26.12.1 ran the tests) | the runtime that ran the tests |
| Standard library | `gleam_stdlib` 1.2.0 (1.0.0 published 2026-04-18) | Hex |
| Processes | `gleam_erlang` 1.3.0, `gleam_otp` 1.3.0 (both 1.0.0 on 2025-06-12) | Hex |
| JSON | `gleam_json` 3.1.0 | Hex |
| Tests | `gleeunit` 1.11.0 | Hex |
| Kit | none: there is no Gleam-TOPS yet (POIRE-TOPS §10) | |

### 0.2 The exemplar packages

Every other language in the series keeps its exemplars in its TOPS kit, under `poire/<language>/`, so the kit's own gate checks them (POIRE-TOPS §11). Gleam has no kit, so its exemplars live in this repository, under `gleam/`, and a workflow of their own is their gate (`.github/workflows/gleam.yml`). They move to `poire/gleam/` in Gleam-TOPS when it exists.

| Package | Target | Holds |
|---|---|---|
| `gleam/core`, `poire_core` | Erlang and JavaScript | Wire frames, a transfer parsed at the edge, an access table, a budgeted fit, a checkout, an environment read through typed shims |
| `gleam/otp`, `poire_otp` | Erlang | A supervised meter, startup-minted names, binary retention, a timing bench under `dev/` |
| `gleam/fixtures/*` | as each `proof.toml` says | Counter-examples, in six packages |

The gate runs, on each push: `gleam format --check`; `gleam build --warnings-as-errors` on each target; `gleam test` on each target; the bench; a probe for `echo` (GL-19); and the lint proof.

**The lint proof.** Gleam has no linter apart from its compiler, so the compiler is the detector to hold counter-examples to. `gleam/tools/lintproof.py` builds each fixture package on the targets its `proof.toml` names and requires exactly the diagnostics its markers name: `// want-below: <title>` for a warning on the next line, `// want-error-below: <title>` for an error, either with an optional target. A fixture that marks errors must fail to build with exactly those errors. One that marks none must build with exactly the marked warnings, and a file with no marker proves the compiler says nothing about it. The `silent` package is seventeen such files: each condition the compiler cannot see, held to that silence, so the day a compiler release starts reporting one, the proof fails and the catalog gets updated.

**Conventions.** A fenced code block is an excerpt, its file named above it. Inline code is vocabulary.

### 0.3 Evidence of record

Run on an Apple M4 machine running macOS, 2026-11-28, from `gleam/`:

```text
core   gleam format --check src test                          ok
       gleam build --warnings-as-errors --target erlang       ok
       gleam build --warnings-as-errors --target javascript   ok
       gleam test --target erlang                             27 passed, no failures
       gleam test --target javascript --runtime nodejs        27 passed, no failures
otp    gleam format --check src test dev                      ok
       gleam build --warnings-as-errors                       ok
       gleam test                                             13 passed, no failures
lint proof   6 packages, 0 failures
  deep_recursion (erlang)       0 diagnostics; run exits 0, prints 1000000
  deep_recursion (javascript)   0 diagnostics; run exits 1, "Maximum call stack size exceeded"
  forged_opaque (erlang, javascript)   2 errors each, as marked
  one_target (erlang)           0 diagnostics
  one_target (javascript)       1 error, as marked
  removed_api (erlang)          9 errors, as marked
  silent (erlang)               0 diagnostics, as marked
  warned (erlang)               6 warnings, as marked
  warned (javascript)           7 warnings, as marked
```

The OTP tests crash processes on purpose (GL-01, GL-06), so their output carries Erlang crash reports. Those are the evidence, not failures.

The gate ran the same steps on GitHub's `ubuntu-24.04` x86-64 runner, with the same results, and its bench kept both shapes: at 16,000 items `list.append` took 249,873 µs against 304 µs for the cure, and at a million chunks the flattened tree took 976,184 µs against 49,634 µs for `<>`.

### 0.4 What running the code found

Every Gleam claim in the assessment was read, not run. Running them changed four findings and turned up three more:

1. **The removed APIs are errors, not deprecation warnings.** The assessment (§3.4) said the compiler covers the sketch's stale-API failures with deprecation warnings. `gleam_stdlib` 1.2.0 deprecates nothing: `string_builder`, `iterator`, `result.then`, `io.debug`, `dynamic.field` and the rest are gone, and code that names them does not build (GL-11).
2. **`echo` draws no warning.** The sketch and the assessment both had the compiler warn about leftover `echo`. It does not: `gleam build --warnings-as-errors` passes it, and only `gleam publish` refuses it (since 1.9). An application that is never published can ship it. The gate's probe stands in (GL-19).
3. **A send to a name with no process panics.** The sketch said callers holding a named subject "never break" across a restart. `process.send` on a named subject runs `let assert Ok(pid) = named(name) as "Sending to unregistered name"`, so during the restart window the caller crashes (GL-06).
4. **Small slices do not pin their parent.** The sketch warned against keeping "tiny sub-slices" of large packets. On OTP 29, a slice of 64 bytes or fewer is copied when it is matched; it is slices of 65 bytes and up that keep the whole packet alive (GL-23).
5. **A new condition: the targets decode JSON numbers differently.** `decode.int` rejects `2.0` on Erlang and accepts it on JavaScript, and `decode.float` does the reverse for `2` (GL-07).
6. **`list.range` is also gone.** The exemplars' own first draft called it, and the build refused. It joins the removed-API list (GL-11).
7. **`<>` in a fold is linear on the BEAM.** The sketch said string concatenation in a fold "copies buffers repeatedly". On the BEAM it does not, and a `StringTree` flattened back into a `String` is twenty-four times slower than the concatenation it replaced (GL-26).

## 1. Diagnosis

28 conditions, grouped by pillar in precedence order (POIRE-TOPS §3).

### 1.1 Refined

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GL-01 | Laundered external | deficiency | PX-01 | `@external` bound straight to a host function whose arguments or result differ from the Gleam signature: a charlist for a `String`, `false` for a `Result`, a raise for an error value | The compiler trusts an external's signature; binding is one line, a shim is a file |
| GL-02 | `let assert` on input | deficiency | PX-01 | `let assert Ok(x) =` on data a user, a peer or a file controls, in handlers, decoders and actor loops | It spares changing a caller's return type |
| GL-03 | Transparent invariant | deficiency | none | A validated value declared `pub type`, so any module can call its constructor and skip the check | `pub type` is the default spelling; `opaque` is an extra word |
| GL-04 | Minted name | deficiency | PX-08 | `process.new_name` in a handler, a loop or a child process | The prefix looks like a key; each call makes a new atom instead |
| GL-05 | Orphan actor | deficiency | PX-02 | `actor.start` outside a supervisor's child specification | Starting an actor needs no supervisor, so the first draft has none |
| GL-06 | Supervision overclaim | deficiency | none | A caller that sends to a named subject in a request path as if it were always reachable; state that must survive held only in an actor | "Let it crash" read as "nothing is lost" |
| GL-07 | Target-split decode | deficiency | none | `decode.int` or `decode.float` on JSON numbers in a module that runs on both targets | JavaScript has one number type, Erlang two, and the parsers keep the difference |
| GL-08 | One-target external | deficiency | none | A shared module calling an external with an `erlang` implementation and no `javascript` one, or the reverse | The Erlang build passes; nobody built the other target |
| GL-09 | Unsafe integer | deficiency | none | `Int` values past 2^53 in code that runs on JavaScript: money in cents, ids, counters | On JavaScript an `Int` is a double |
| GL-10 | Type theatre | excess | PX-10 | An `opaque type` whose constructor accepts every value, guarding no invariant | Opaque types are praised, so every `String` gets one |

### 1.2 Idiomatic

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GL-11 | Removed API | deficiency | PX-04 | `gleam/string_builder`, `gleam/bytes_builder`, `gleam/iterator`, `gleam/queue`, `gleam/regex`, `result.then`, `io.debug`, `string.trim_left`, `list.range`, `dynamic.field`, `dynamic.decode3` | Training data older than `gleam_stdlib` 1.0 |
| GL-12 | Staircase | deficiency | none | One `case` per fallible step, each nested in the last | Gleam has no early return; `use` is unfamiliar |
| GL-13 | Misread `use` scope | deficiency | none | Code below a chain of `use` lines, meant to run after them | Read as Go's `defer` or Rust's `?`: everything below a `use` is its callback |
| GL-14 | Vtable record | deficiency | PX-03 | A record of closures standing in for a trait, for a closed set of shapes | Gleam has no traits; the record is the nearest thing |
| GL-15 | Redundant capture | deficiency | none | `value |> f(_, b)` where the pipe already fills the first argument | Habit from languages whose pipe needs a placeholder |
| GL-16 | Dynamic in the core | deficiency | PX-01 | Typed values turned into `Dynamic` inside the program and decoded back | A generic container wanted where Gleam has none |
| GL-17 | Transitive import | deficiency | none | Importing a module from a package `gleam.toml` does not list | It resolved, so it looked declared |

### 1.3 Elegant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GL-18 | Mega-module | deficiency | none | A `types.gleam` holding every domain type, where every helper can build every value | Layers carried in from frameworks; one file feels tidy |
| GL-19 | Leftovers | deficiency | none | `todo`; `echo` | Debugging aids that compile |
| GL-20 | Dead rows | deficiency | none | A `case` clause that can never match; a comparison that is always true | Rows added for safety, after the table was already total |

### 1.4 Optimal

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GL-21 | Tail append | deficiency | PX-07 | `list.append(kept, [item])` inside a recursive loop | Arrays append at the end; cons lists do not |
| GL-22 | Length for emptiness | deficiency | none | `list.length(xs) == 0`, `> 0`, `!= 0` | `len(xs) == 0` is idiomatic elsewhere |
| GL-23 | Pinned parent | deficiency | none | A matched slice over 64 bytes kept in long-lived state | A slice looks like its own value |
| GL-24 | Wrong collection | deficiency | none | `list.key_find` on every lookup; `list.append` to enqueue | Lists are the literal syntax at hand |
| GL-25 | Unbounded mailbox | deficiency | PX-08 | A send-only actor protocol with no backpressure and no shedding | `process.send` never blocks, so the sender never learns |
| GL-26 | Flattened tree | excess | PX-09 | A `StringTree` built and then turned back into a `String` with `to_string` | "Use a tree for many concatenations" taken past where it holds |

### 1.5 Performant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GL-27 | Single-actor funnel | deficiency | none | Stateless work (parsing, validation, pure queries) sent through one actor | Actors are the BEAM's famous feature, so everything becomes one |
| GL-28 | Deep body recursion on JavaScript | deficiency | none | A recursive call that is not the last thing its branch does, over input that can be long, in code that runs on JavaScript | Body recursion is normal and fast on the BEAM, which grows its stack on the heap |

## 2. Prognosis

Gleam has no coverage, CRAP or mutation tooling yet, so the prognostic act is the thinnest of the four here: no number forecasts where the next condition will form. The column *Forecast by* is mostly the compiler, the proof or nothing.

| id | If left | Forecast by | Matters most in |
|---|---|---|---|
| GL-01 | `badarg` or `case_clause` far from the binding, on the first real call | None; a test of the external | FFI modules |
| GL-02 | One bad request crashes its process, and an actor's crash takes every other caller's state | None | Handlers, actor loops |
| GL-03 | Invalid values built where the check was skipped; defensive re-checks everywhere | None; a Phantom query for constructors used outside their module | Domain types |
| GL-04 | Lookups that never find the process; an atom table that fills until the VM stops | None | Request paths |
| GL-05 | An actor that dies with no restart, and subjects that point at nothing | None | Services |
| GL-06 | Request processes crashing during a restart; counts silently reset | None | Anything named and supervised |
| GL-07 | A payload accepted on one target and refused on the other | Tests run on both targets with the same inputs | Shared decoding code |
| GL-08 | A library that breaks for every JavaScript user | The other target's build | Libraries |
| GL-09 | Amounts and ids silently rounded on JavaScript | The compiler, for literals only | Money, ids |
| GL-10 | A module, a type and three functions that prove nothing | Review | Domain types |
| GL-11 | A build that fails at once | The compiler | Every agent edit |
| GL-12 | Logic that cannot be read in one pass; rows missed in review | None | Parsers, validation |
| GL-13 | Audit, cleanup or logging that silently does not run on failure | None; a test of the failing path | Handlers, transactions |
| GL-14 | Closed sets whose cases the compiler can no longer count | None | Domain modelling |
| GL-15 | Noise, until the formatter removes it | `gleam format --check`; the compiler | Pipelines |
| GL-16 | Decode failures inside code that was already typed | None | Generic helpers |
| GL-17 | A build that breaks when a dependency drops its own dependency | The compiler (not on a cached build: §4.3) | Every package |
| GL-18 | Every type reachable from everywhere; invariants nobody owns | Phantom fan-in | Applications |
| GL-19 | `todo` panics in production; `echo` noise in logs | The compiler for `todo`; the gate's probe for `echo` | Everywhere |
| GL-20 | Rows that mislead the reader about what is possible | The compiler | Tables |
| GL-21 | Quadratic time: 0.4 s at 16,000 items where the cure takes 0.2 ms | None; the bench | Accumulating loops |
| GL-22 | A linear walk where a constant check would do | The compiler | Queues, guards |
| GL-23 | Memory held for the life of the state, sized by the largest packet seen | None; `binary:referenced_byte_size` in a test | Sessions, caches |
| GL-24 | Linear lookups and quadratic queues as data grows | None | Lookups, work queues |
| GL-25 | Memory exhaustion under load; latency that grows with the backlog | None | Metrics, logging, fan-in |
| GL-26 | Work that costs more than the concatenation it replaced | None; the bench | Rendering |
| GL-27 | Throughput capped at one scheduler, latency set by the queue | None | Services |
| GL-28 | `RangeError: Maximum call stack size exceeded` on long input | None; a run on JavaScript | Libraries, browser code |

## 3. Cure

### 3.1 Refined

**GL-01 laundered external.** An external's signature is a promise the compiler cannot check, so put the code that keeps it next to the binding. Bind to a shim of your own, written in the host language, whose result is exactly the Gleam type: `{ok, _} | {error, nil}` for a `Result`, a UTF-8 binary for a `String`. The environment read below has one shim per target.

*Excerpt from `gleam/core/src/poire_core/env.gleam`:*

```gleam
/// Reads an environment variable: `Error(Nil)` when it is not set.
///
/// Each target has its own implementation, and each shim converts the host's
/// answer into the `Result` the signature promises. The compiler trusts an
/// external's signature without checking it, so the shim is where the
/// promise is kept.
@external(erlang, "poire_core_ffi", "get_env")
@external(javascript, "../poire_core_ffi.mjs", "get_env")
pub fn get(name: String) -> Result(String, Nil)
```

*Excerpt from `gleam/core/src/poire_core_ffi.erl`:*

```erlang
get_env(Name) ->
    case os:getenv(unicode:characters_to_list(Name)) of
        false -> {error, nil};
        Value -> {ok, unicode:characters_to_binary(Value)}
    end.
```

*Excerpt from `gleam/core/src/poire_core_ffi.mjs`:*

```js
export function get_env(name) {
  const value = globalThis.process?.env?.[name];
  return value === undefined ? new Error(undefined) : new Ok(value);
}
```

A host function whose types already match needs no shim. `binary:copy/1` takes a binary and returns one, so `poire_otp/retain` binds it directly (GL-23). The test is whether every value of the Gleam argument type is one the host function accepts, and every value it can return is one of the Gleam result type.

The counter-example binds `os:getenv/1` straight to `String -> String`. It compiles, with no warning:

*Excerpt from `gleam/fixtures/silent/src/silent/laundered.gleam`:*

```gleam
@external(erlang, "os", "getenv")
pub fn getenv(name: String) -> String
```

and the first call crashes. The test holds both halves:

*Excerpt from `gleam/otp/test/poire_otp/laundered_test.gleam`:*

```gleam
@external(erlang, "os", "getenv")
fn laundered_getenv(name: String) -> String

pub fn a_laundered_external_crashes_at_run_time_test() {
  let assert process.Abnormal(_) =
    support.exit_of(fn() { laundered_getenv("PATH") })
}
```

The crash is `badarg` from `os:getenv(<<"PATH">>)`: the function takes a charlist.

**GL-02 `let assert` on input.** Return the failure. A parser returns `Result`, its callers `use` it with `result.try`, and the error type names each way the input can be wrong (`TransferError` in GL-03). Keep `let assert` for what the program itself guarantees: a test's arrangement, a value just built by a total function, a startup step whose failure should stop the release. The counter-example crashes the request process on `?page_size=ten`:

*Excerpt from `gleam/fixtures/silent/src/silent/let_assert.gleam`:*

```gleam
pub fn page_size(query_value: String) -> Int {
  let assert Ok(size) = int.parse(query_value)
  size
}
```

**GL-03 transparent invariant.** Give the validated value an `opaque` type in a module of its own, with a constructor that returns `Result` and accessors that read it. Decode the wire shape into a private type first, so no module but this one ever holds an unchecked transfer. This answers flag L3: the sketch decoded into the same public type it returned, so any caller could build one with negative cents.

*Excerpt from `gleam/core/src/poire_core/transfer.gleam`:*

```gleam
pub opaque type Transfer {
  Transfer(from: String, to: String, cents: Int)
}
```

```gleam
type Unchecked {
  Unchecked(from: String, to: String, cents: Int)
}
```

```gleam
pub fn parse(payload: String) -> Result(Transfer, TransferError) {
  use unchecked <- result.try(
    json.parse(payload, unchecked_decoder())
    |> result.map_error(InvalidJson),
  )
  let from = string.trim(unchecked.from)
  let to = string.trim(unchecked.to)
  let cents = unchecked.cents
  use <- bool.guard(when: from == "" || to == "", return: Error(BlankAccount))
  use <- bool.guard(when: from == to, return: Error(SameAccount))
  use <- bool.guard(when: cents <= 0, return: Error(NonPositiveAmount(cents)))
  use <- bool.guard(
    when: cents > max_cents,
    return: Error(AmountTooLarge(cents)),
  )
  Ok(Transfer(from:, to:, cents:))
}
```

The proof that the door is shut is a fixture that tries to open it. Built on both targets, it must fail with these two errors:

*Excerpt from `gleam/fixtures/forged_opaque/src/forged_opaque/forge.gleam`:*

```gleam
pub fn oversized_frame() {
  // want-error-below: Unknown module value
  wire.Frame(channel: 70_000, payload: <<>>)
}

pub fn negative_transfer() {
  // want-error-below: Unknown module value
  transfer.Transfer(from: "a", to: "b", cents: -500)
}
```

The compiler's own words: "`Frame` is only a type, it cannot be imported as a value."

`wire.Frame` uses the same pattern for flag L2. The sketch's encoder wrote `len:size(16)` and `channel:size(16)` with no check, so a payload over 65,535 bytes silently truncated its length field and the packet no longer decoded. Here a `Frame` can hold only what its fields can carry, so `encode` cannot fail and needs no `Result`:

*Excerpt from `gleam/core/src/poire_core/wire.gleam`:*

```gleam
pub fn new(
  channel channel: Int,
  payload payload: BitArray,
) -> Result(Frame, FrameError) {
  let bytes = bit_array.byte_size(payload)
  let channel_fits = channel >= 0 && channel <= max_field
  let whole_bytes = bit_array.bit_size(payload) == bytes * 8
  case channel_fits, whole_bytes, bytes <= max_field {
    False, _, _ -> Error(ChannelOutOfRange(channel))
    True, False, _ -> Error(PayloadNotWholeBytes)
    True, True, False -> Error(PayloadTooLarge(bytes:))
    True, True, True -> Ok(Frame(channel:, payload:))
  }
}
```

The tests cover every boundary: channels 0, 1 and 65,535 crossed with payloads of 0, 1, 64, 65 and 65,535 bytes all survive `decode(encode(frames))`, and channel −1, channel 65,536, a 3-bit payload and a 65,536-byte payload are each refused with their own error.

**GL-04 minted name, GL-05 orphan actor, GL-06 supervision overclaim.** Three faults at the process door, cured together. Mint every name once, at startup, and pass the names down; `gleam_erlang`'s own documentation says never to call `new_name` dynamically, because each call creates an atom and the atom table is never collected. Start every long-lived actor as a supervisor's child. And say what supervision does and does not do.

*Excerpt from `gleam/otp/src/poire_otp/app.gleam`:*

```gleam
/// Mints the application's names. Call it once, at startup, and pass the
/// result down: each call creates new atoms, and the atom table is never
/// collected.
pub fn names() -> Names {
  Names(meter: process.new_name("poire_meter"))
}
```

```gleam
pub fn start(
  names: Names,
) -> Result(actor.Started(Supervisor), actor.StartError) {
  static_supervisor.new(static_supervisor.OneForOne)
  |> static_supervisor.restart_tolerance(intensity: 5, period: 10)
  |> static_supervisor.add(meter.supervised(names.meter))
  |> static_supervisor.start
}
```

*Excerpt from `gleam/otp/src/poire_otp/meter.gleam`:*

```gleam
pub fn supervised(name: Name(Message)) -> ChildSpecification(Subject(Message)) {
  supervision.worker(fn() {
    actor.new(dict.new())
    |> actor.named(name)
    |> actor.on_message(handle)
    |> actor.start
  })
}
```

Supervision restarts the process under the same name. It does not restore the counts, which lived in the process that crashed. Between the crash and the restart, the name has no process, and in `gleam_erlang` 1.3.0 a `process.send` to a named subject then panics in the sender, as `actor.call` does. That is ordinary OTP behaviour (`gen_server:call` to a dead name exits the caller too), and the sketch's comment, "callers holding `process.named_subject(name)` never break", was wrong about it (flag L4). The tests prove each half:

*Excerpt from `gleam/otp/test/poire_otp/meter_test.gleam`:*

```gleam
pub fn a_restart_keeps_the_name_and_loses_the_counts_test() {
  let names = app.names()
  let assert Ok(_) = app.start(names)
  let assert Ok(Nil) = meter.hit(names.meter, "acme")
  assert meter.count(names.meter, "acme", within: 100) == 1

  let assert Ok(first) = process.named(names.meter)
  process.kill(first)
  let _second = support.await_new_holder(names.meter, first, 200)

  assert meter.count(names.meter, "acme", within: 100) == 0
}
```

```gleam
pub fn a_send_to_a_name_with_no_process_crashes_the_sender_test() {
  let name = process.new_name("poire_nobody")
  let assert process.Abnormal(_) =
    support.exit_of(fn() { process.send(process.named_subject(name), "hello") })
}
```

```gleam
pub fn every_call_to_new_name_adds_an_atom_test() {
  let before = vm.atom_count()
  list.repeat(Nil, 100)
  |> list.each(fn(_) { process.new_name("poire_minted") })
  assert vm.atom_count() - before >= 100
}
```

So the meter's read, `count`, says that it panics, and its write, `hit`, checks for a process first and drops the hit instead (GL-25 shows it). A design that needs counts to survive a crash keeps them outside the process: in ETS, a database, or a second process that only stores.

**GL-07 target-split decode.** Decide what a number on the wire may look like, then write a decoder that gives that answer on both targets. JavaScript's `JSON.parse` turns `250.0` into the same value as `250`; Erlang's keeps it a float, and `decode.int` refuses it. Measured on both targets with `gleam_json` 3.1.0:

| JSON | Decoder | Erlang | JavaScript |
|---|---|---|---|
| `2.0` | `decode.int` | `Error(UnableToDecode([DecodeError("Int", "Float", [])]))` | `Ok(2)` |
| `2` | `decode.float` | `Error(UnableToDecode([DecodeError("Float", "Int", [])]))` | `Ok(2.0)` |

The transfer's amount accepts a whole number written either way, and refuses a fraction on both:

*Excerpt from `gleam/core/src/poire_core/transfer.gleam`:*

```gleam
/// An integer, written as `250` or `250.0`. JavaScript's JSON parser cannot
/// tell the two apart, while Erlang's decodes the second as a `Float`, so a
/// bare `decode.int` gives the targets different answers for one payload.
/// Accepting both makes them agree. A fraction such as `1.5` fails on both.
fn whole_number() -> Decoder(Int) {
  decode.one_of(decode.int, or: [
    {
      use number <- decode.then(decode.float)
      let truncated = float.truncate(number)
      case int.to_float(truncated) == number {
        True -> decode.success(truncated)
        False -> decode.failure(0, "Int")
      }
    },
  ])
}
```

Its test, `a_whole_number_written_as_a_float_parses_on_both_targets_test`, runs on each target in the gate.

**GL-08 one-target external.** Give every external in a shared module an implementation for each target, as `env.get` does (GL-01), or keep the module out of the other target's build. The compiler finds the gap only when it builds that target, so the gate builds both. The fixture builds clean on Erlang and must fail on JavaScript:

*Excerpt from `gleam/fixtures/one_target/src/one_target/clock.gleam`:*

```gleam
@external(erlang, "os", "system_time")
fn system_time() -> Int

pub fn now() -> Int {
  // want-error-below javascript: Unsupported target
  system_time()
}
```

**GL-09 unsafe integer.** Bound values that must be exact on both targets at 2^53 − 1, and say so where the bound lives. The compiler warns about literals past the bound on JavaScript (since 1.6.0, 2024-11-18), and the `warned` fixture holds that warning; it cannot see values computed or parsed at run time. The transfer's bound:

*Excerpt from `gleam/core/src/poire_core/transfer.gleam`:*

```gleam
/// The largest amount both targets hold exactly. On JavaScript an `Int` is a
/// double, so a larger value may already have been rounded by the parser.
pub const max_cents = 9_007_199_254_740_991
```

A request for 9,007,199,254,740,993 cents is refused on both targets, though each sees a different number: Erlang the exact value, JavaScript a value already rounded to 2^53 by its parser.

**GL-10 type theatre.** An opaque type earns its module when its constructor can refuse something. `Frame`'s constructor refuses three ways and `Transfer`'s parser five. The counter-example refuses nothing:

*Excerpt from `gleam/fixtures/silent/src/silent/theatre.gleam`:*

```gleam
pub opaque type Sku {
  Sku(String)
}

pub fn new(text: String) -> Sku {
  Sku(text)
}

pub fn to_string(sku: Sku) -> String {
  let Sku(text) = sku
  text
}
```

A plain `String`, or a `pub type Sku { Sku(String) }` when only the name is wanted, says the same with less.

### 3.2 Idiomatic

**GL-11 removed API.** Write against the declared floor. Each name below is gone from `gleam_stdlib` 1.2.0, and the `removed_api` fixture holds the compiler to refusing each one (nine errors across seven modules):

| Written | Error | Now |
|---|---|---|
| `import gleam/string_builder` | Unknown module | `gleam/string_tree` |
| `import gleam/bytes_builder` | Unknown module | `gleam/bytes_tree` |
| `import gleam/iterator` | Unknown module | the `gleam_yielder` package |
| `import gleam/queue` | Unknown module | the `gleam_deque` package |
| `import gleam/regex` | Unknown module | the `gleam_regexp` package |
| `result.then` | Unknown module value | `result.try` |
| `io.debug` | Unknown module value | the `echo` keyword (1.9.0, 2025-03-09) |
| `string.trim_left`, `drop_left` | Unknown module value | `string.trim_start`, `drop_start` |
| `list.range` | Unknown module value | `int.range`, which folds |
| `dynamic.field`, `dynamic.decode3` | Unknown module value | `gleam/dynamic/decode` |

The fixture holds `string_builder`, `iterator`, `result.then`, `io.debug`, `trim_left`, `list.range` and `dynamic.field`; the module list of `gleam_stdlib` 1.2.0 confirms the rest are absent. This is the one condition the compiler always catches, so its cost is a wasted edit cycle, not a bug. Bezel's trigger (§4.1) saves the cycle.

**GL-12 staircase.** Flatten fallible steps with `use` and `result.try`, and preconditions with `use <- bool.guard`. `transfer.parse` (GL-03) is five checks deep and never indents past one level. The counter-example, `gleam/fixtures/silent/src/silent/staircase.gleam`, nests three `case` expressions to parse a host and port; the compiler accepts it without comment.

**GL-13 misread `use` scope.** Everything below a `use`, to the end of its block, is the callback, and a failed `result.try` skips all of it. To run something after a chain whatever its outcome, close the chain in a block and work on the block's value:

*Excerpt from `gleam/core/src/poire_core/checkout.gleam`:*

```gleam
/// The `use` lines sit inside a block. Everything below a `use`, to the end of
/// its block, becomes the callback, and a failed step skips it. So the audit
/// is written after the block, where it runs on every path.
pub fn checkout(order: Order) -> #(Result(Int, CheckoutError), Audit) {
  let total = {
    use lines <- result.try(non_empty(order.lines))
    use cents <- result.try(list.try_map(lines, price))
    Ok(int.sum(cents))
  }
  #(total, Audit(order: order.id, outcome: outcome(total)))
}
```

The counter-example writes the audit below the chain, where it runs only when every step succeeded:

*Excerpt from `gleam/fixtures/silent/src/silent/use_scope.gleam`:*

```gleam
pub fn checkout(
  order_id: String,
  lines: List(Line),
  write_audit: fn(String, String) -> Nil,
) -> Result(Int, String) {
  use lines <- result.try(case lines {
    [] -> Error("empty")
    _ -> Ok(lines)
  })
  use cents <- result.try(
    list.try_map(lines, fn(line) {
      case line.quantity > 0 {
        True -> Ok(line.quantity * line.unit_cents)
        False -> Error("quantity of " <> line.sku)
      }
    }),
  )
  let total = int.sum(cents)
  write_audit(order_id, "priced " <> int.to_string(total))
  Ok(total)
}
```

The tests `an_empty_order_is_still_audited_test` and `a_bad_line_is_still_audited_test` hold the cure to its promise.

**GL-14 vtable record.** For a closed set of shapes, write a custom type and a `case`; the compiler then counts the shapes for you. Pass a function, or a record of one or two functions, only where the set is genuinely open: an effect a test replaces, a strategy the caller supplies. The counter-example, `gleam/fixtures/silent/src/silent/vtable.gleam`, wraps two shapes in closures. Several facts deciding one answer become one table (GL-20 shows it).

**GL-15 redundant capture.** Pipe into the call and leave out the `_` when the value goes first. The compiler warns (since 1.3.0), and `gleam format` removes the capture outright, which is why the gate never formats the fixtures. The sketch said this syntax was "deprecated in Gleam v1.18"; no 1.18 changelog entry says so, and the warning is older.

**GL-16 Dynamic in the core.** Keep `Dynamic` at the edges, where data arrives untyped, and decode it there once. Inside the program the types already say what each value is; turning one into `Dynamic` and back adds a failure path for a value that could not fail. The counter-example is `gleam/fixtures/silent/src/silent/dynamic_core.gleam`.

**GL-17 transitive import.** Declare every package a module imports. The compiler warns (since 1.0), and the `warned` fixture holds it: `transitive.gleam` imports `gleam/json`, which arrives only through `poire_core`. A dependency that drops its own dependency would otherwise break this build without changing a line of it.

### 3.3 Elegant

**GL-18 mega-module.** One module per domain type, named for it, holding the type and the functions that keep its invariant. `wire`, `transfer`, `access`, `checkout` and `meter` each own one idea, and each opaque type's constructor is visible only where its invariant is kept. A `types.gleam` of everything gives every helper the constructors, which undoes GL-03. There is no fixture: a single file shows nothing, and the measure is fan-in across a whole package, a Phantom query (§4.1).

**GL-19 leftovers.** Finish or remove `todo` before merging; the compiler warns about it, and the `warned` fixture holds that. Remove `echo` before merging too, and do not rely on the compiler to notice: `gleam build --warnings-as-errors` passes it, and the `silent` fixture holds that silence. Only `gleam publish` refuses `echo` (since 1.9.0). The gate's probe covers the gap for the exemplars:

*Excerpt from `.github/workflows/gleam.yml`, path relative to the repository root:*

```yaml
      - name: no echo left in the exemplars
        run: |
          if grep -rnE '(^|\|>)[ ]*echo\b' gleam/core/src gleam/otp/src; then
            echo "echo left in exemplar source"; exit 1
          fi
```

**GL-20 dead rows.** Write the decision as one total table and stop when it is total. Three facts decide edit access here; one `case` over all three holds it, and binding `owner` in the third row says what the answer depends on:

*Excerpt from `gleam/core/src/poire_core/access.gleam`:*

```gleam
/// The compiler checks this table: a missing row fails the build, and a row
/// that can never match is a warning.
pub fn can_edit(role: Role, visibility: Visibility, is_owner: Bool) -> Bool {
  case role, visibility, is_owner {
    Admin, _, _ -> True
    Editor, Public, _ -> True
    Editor, Private, owner -> owner
    Viewer, _, _ -> False
  }
}
```

A missing row is a compile error. An extra row that can never match is a warning, and the `warned` fixture holds it:

*Excerpt from `gleam/fixtures/warned/src/warned/table.gleam`:*

```gleam
pub fn can_delete(role: Role, is_owner: Bool) -> Bool {
  case role, is_owner {
    Admin, _ -> True
    Viewer, owner -> owner
    // want-below: Unreachable pattern
    Admin, True -> True
  }
}
```

### 3.4 Optimal

**GL-21 tail append.** Prepend while walking and reverse once at the end. Each step then costs the same however much has been kept.

*Excerpt from `gleam/core/src/poire_core/fit.gleam`:*

```gleam
fn fit_loop(
  items: List(a),
  left: Int,
  cost: fn(a) -> Int,
  kept: List(a),
) -> #(List(a), List(a)) {
  case items {
    [] -> #(list.reverse(kept), [])
    [item, ..rest] -> {
      let item_cost = cost(item)
      case item_cost <= left {
        True -> fit_loop(rest, left - item_cost, cost, [item, ..kept])
        False -> #(list.reverse(kept), items)
      }
    }
  }
}
```

The bench in `gleam/otp/dev/poire_otp/bench.gleam` times `fit` against the same loop written with `list.append(kept, [item])`. Each figure is the median of five runs, in microseconds, measured on an Apple M4 with OTP 29 (§0.3):

| n | prepend, reverse | `list.append` | ratio |
|---|---|---|---|
| 2,000 | 16 | 4,510 | 281× |
| 4,000 | 31 | 19,931 | 642× |
| 8,000 | 64 | 92,808 | 1,450× |
| 16,000 | 193 | 392,858 | 2,035× |

Each doubling of n multiplies the `list.append` time by four or more, as a quadratic does. This is a deficiency, so its cure needs no warrant (POIRE-TOPS §3, rule 1); the bench is here because the sketch claimed it without one. The counter-example is `gleam/fixtures/silent/src/silent/tail_append.gleam`.

**GL-22 length for emptiness.** Match `[]` or call `list.is_empty`. The compiler warns about `list.length(xs) == 0` (since 1.0) and about `> 0` and the other comparisons (since 1.13.0), and the `warned` fixture holds it.

**GL-23 pinned parent.** On the BEAM, a binary over 64 bytes lives off-heap and is shared by reference, and matching a slice out of it makes a sub-binary that points into the parent. Measured on OTP 29: a slice of 64 bytes or fewer is copied as it is matched; a slice of 65 bytes keeps the whole parent alive.

| Slice matched out of a 1 MB binary | Bytes it keeps alive |
|---|---|
| 10 bytes | 10 |
| 64 bytes | 64 |
| 65 bytes | 1,000,067 |
| 1,000 bytes | 1,001,002 |

So the condition is not "tiny" slices, as the sketch had it, but medium ones held for a long time. Copy a slice before storing it in state that outlives the packet:

*Excerpt from `gleam/otp/src/poire_otp/retain.gleam`:*

```gleam
/// The payload in a binary of its own. A payload matched out of a packet is a
/// sub-binary: it keeps the whole packet alive for as long as it is held.
pub fn keep_payload(frame: Frame) -> BitArray {
  copy(wire.payload(frame))
}

/// How many bytes of binary the frame's payload keeps alive.
pub fn retained_bytes(frame: Frame) -> Int {
  referenced_byte_size(wire.payload(frame))
}

// Both functions take a binary, and a bit string that is not whole bytes makes
// them raise. They stay private and receive only a frame's payload, which
// `wire.new` guarantees is whole bytes.
@external(erlang, "binary", "copy")
fn copy(bytes: BitArray) -> BitArray

@external(erlang, "binary", "referenced_byte_size")
fn referenced_byte_size(bytes: BitArray) -> Int
```

Both externals are private. `binary:copy/1` raises on a bit string that is not whole bytes, and `Frame`'s invariant (GL-03) guarantees whole bytes, so the type discharges the precondition the external would otherwise leave to luck. This answers flag L5: the sketch offered `bit_array.concat` as the copy, and it is not one. `bit_array.concat([slice])` returns the same sub-binary, and the test `concat_of_one_slice_is_not_a_copy_test` holds that.

*Excerpt from `gleam/otp/test/poire_otp/retain_test.gleam`:*

```gleam
pub fn a_payload_over_64_bytes_keeps_the_whole_packet_alive_test() {
  let packet = packet(65)
  assert retain.retained_bytes(first_frame(packet))
    == bit_array.byte_size(packet)
}
```

```gleam
pub fn a_payload_of_64_bytes_or_fewer_is_copied_by_the_match_test() {
  assert retain.retained_bytes(first_frame(packet(64))) == 64
  assert retain.retained_bytes(first_frame(packet(10))) == 10
}
```

The copy is an O technique, and it needs a warrant like any other (POIRE-TOPS §3, rule 3): state that outlives the packet. A slice used and dropped within one request needs no copy.

**GL-24 wrong collection.** Use `gleam/dict` for lookups by key, `gleam_deque` for a queue, and `gleam_yielder` for a sequence too long to hold. An association list is fine for a handful of fixed entries; past that, each lookup walks it. The counter-example is `gleam/fixtures/silent/src/silent/assoc.gleam`.

**GL-25 unbounded mailbox.** A sender that never waits can outrun its receiver, and nothing bounds a process's mailbox. Either make the protocol a call, so the sender waits, or shed past a stated backlog. The meter's `hit` is fire-and-forget, so it sheds:

*Excerpt from `gleam/otp/src/poire_otp/meter.gleam`:*

```gleam
/// The most hits that may wait in the meter's mailbox. Past it, hits are shed.
pub const max_backlog = 10_000

/// Why a hit was not counted.
pub type Dropped {
  /// No process holds the name, as while the supervisor restarts the meter.
  NoMeter
  /// The meter is `max_backlog` messages behind.
  Overloaded
}

/// Counts a hit, or sheds it. A sender that outpaces the meter would otherwise
/// grow its mailbox without bound. The lookup and the send are two steps, so
/// the check narrows the window in which a caller can crash to the gap
/// between them; it does not close it.
pub fn hit(name: Name(Message), tenant: String) -> Result(Nil, Dropped) {
  use meter <- result.try(process.named(name) |> result.replace_error(NoMeter))
  let behind = vm.queue_length(meter) >= max_backlog
  use <- bool.guard(when: behind, return: Error(Overloaded))
  Ok(process.send(process.named_subject(name), Hit(tenant:)))
}
```

The bound is soft: senders that pass the check together can each add one message past it. The test suspends the meter, sends `max_backlog` hits, sees the next one shed, then resumes and counts exactly `max_backlog`:

*Excerpt from `gleam/otp/test/poire_otp/meter_test.gleam`:*

```gleam
pub fn hits_past_the_backlog_are_shed_test() {
  let names = app.names()
  let assert Ok(_) = app.start(names)
  let assert Ok(pid) = process.named(names.meter)
  system.suspend(pid)
  list.repeat(Nil, meter.max_backlog)
  |> list.each(fn(_) {
    let assert Ok(Nil) = meter.hit(names.meter, "acme")
  })
  assert meter.hit(names.meter, "acme") == Error(meter.Overloaded)
  system.resume(pid)
  assert meter.count(names.meter, "acme", within: 1000) == meter.max_backlog
}
```

**GL-26 flattened tree.** Use `StringTree` or `BytesTree` when the result goes to a socket or a file as iodata, which the BEAM writes without flattening. When the result must be a `String`, concatenate with `<>`: on the BEAM, appending to a binary nothing else references extends it in place, so a fold of `<>` is linear. The bench, n chunks of six bytes, median of five runs in microseconds:

| n | `<>` in a fold | `StringTree` built | `StringTree` built, then `to_string` |
|---|---|---|---|
| 10,000 | 132 | 100 | 315 |
| 100,000 | 1,834 | 1,163 | 8,241 |
| 1,000,000 | 29,602 | 19,297 | 719,877 |

Building the tree is cheapest. Flattening it costs twenty-four times the plain concatenation, because `string_tree.to_string` is `unicode:characters_to_binary`, which checks the UTF-8 of every chunk. The sketch's advice to "assemble O(1) tree nodes" instead of concatenating is right for iodata and wrong for a `String`; the counter-example is `gleam/fixtures/silent/src/silent/flattened.gleam`. These figures are for the BEAM. JavaScript's strings are ropes in V8 and were not measured here.

### 3.5 Performant

**GL-27 single-actor funnel.** On the BEAM each request already runs in a process of its own. Keep stateless work, such as parsing, validation and pure computation, as plain functions the caller runs. Reserve an actor for state that must be shared and serialized: the meter holds counts and nothing else, and `transfer.parse` runs wherever it is called. The counter-example, `gleam/fixtures/silent/src/silent/funnel.gleam`, sends every parse through one mailbox, so every caller waits for every other one. No measurement is offered; it would show a queue, and the cure removes the queue, not a constant.

**GL-28 deep body recursion on JavaScript.** Write loops over long input with the recursive call as the last expression of its branch, so it runs in constant stack on both targets. `fit_loop` (GL-21) and `decode_loop` (in `wire`) are both written that way. Body recursion is not a condition on the BEAM: the VM grows its stack on the heap, and the Erlang efficiency guide lists "tail-recursive functions are much faster than recursive functions" among its myths. It is one on JavaScript, and the `deep_recursion` fixture runs the same program on both:

*Excerpt from `gleam/fixtures/deep_recursion/src/deep_recursion.gleam`:*

```gleam
fn total(numbers: List(Int)) -> Int {
  case numbers {
    [] -> 0
    [n, ..rest] -> n + total(rest)
  }
}
```

Over a million items, the Erlang run prints `1000000` and exits 0; the JavaScript run exits 1 with `RangeError: Maximum call stack size exceeded`. The lint proof requires both outcomes.

## 4. Prevention and enforcement

### 4.1 The map

*Today* names what reports the condition now, with no kit. *Proven here* names what the lint proof or a test holds live.

| id | Today | Proven here | Bezel trigger | Status |
|---|---|---|---|---|
| GL-01 | none | `laundered_test`; the `silent` fixture | `@external` naming an `erlang:`, `os:` or other OTP module directly | gap: Gleam-TOPS |
| GL-02 | none | the `silent` fixture | `let assert` outside `main`, tests and startup | gap: Gleam-TOPS |
| GL-03 | none | the `forged_opaque` fixture, for the cure | `pub type` with one constructor and a `parse` or `new` beside it | guidance; Phantom |
| GL-04 | none | `every_call_to_new_name_adds_an_atom_test`; the `silent` fixture | `process.new_name` outside the startup module | gap: Gleam-TOPS |
| GL-05 | none | the `silent` fixture | `actor.start` outside `supervision.worker` | gap: Gleam-TOPS |
| GL-06 | none | the restart and send tests; the `silent` fixture | `process.send(process.named_subject(` in a handler | guidance |
| GL-07 | none | the transfer tests on both targets | `decode.int` or `decode.float` in a module built for both targets | guidance |
| GL-08 | the other target's build | the `one_target` fixture | `@external(erlang` with no `@external(javascript` beside it | judged when both targets build |
| GL-09 | the compiler, literals on JavaScript | the `warned` fixture; the transfer bound test | money or ids as `Int` in a module built for JavaScript | judged in part |
| GL-10 | review | the `silent` fixture | an opaque constructor returning its type, not a `Result` | guidance |
| GL-11 | the compiler | the `removed_api` fixture | any name in the §3.2 table | judged |
| GL-12 | none | the `silent` fixture | `case` nested three deep | guidance |
| GL-13 | none | the checkout tests; the `silent` fixture | statements after a chain of `use <- result.try` | guidance |
| GL-14 | none | the `silent` fixture | a record type whose fields are all functions | guidance |
| GL-15 | the compiler; `gleam format` | the `warned` fixture | `(_,` straight after `|>` | judged |
| GL-16 | none | the `silent` fixture | `dynamic.int(`, `dynamic.string(` and the like outside a boundary module | guidance |
| GL-17 | the compiler, on a fresh build | the `warned` fixture | an import with no matching `gleam.toml` entry | judged |
| GL-18 | none | none | a module named `types` | guidance; Phantom |
| GL-19 | the compiler for `todo`; the gate's probe for `echo` | the `warned` and `silent` fixtures | `todo`; `echo` | judged in part |
| GL-20 | the compiler | the `warned` fixture | none needed | judged |
| GL-21 | none | the bench; the `silent` fixture | `list.append(` inside a recursive function | gap: Gleam-TOPS |
| GL-22 | the compiler | the `warned` fixture | none needed | judged |
| GL-23 | none | the retain tests; the `silent` fixture | a matched `bytes` segment stored in a record, a `Dict` or actor state | guidance |
| GL-24 | none | the `silent` fixture | `list.key_find`; `list.append(queue, [` | guidance |
| GL-25 | none | the shedding test | an actor message sent with `process.send` and never answered | guidance |
| GL-26 | none | the bench; the `silent` fixture | `string_tree.to_string` at the end of a fold | guidance |
| GL-27 | none | the `silent` fixture | an actor whose state is `Nil` | guidance |
| GL-28 | a run on JavaScript | the `deep_recursion` fixture | `n + f(rest)` and the like in a module built for JavaScript | gap: Gleam-TOPS |

Of 28 conditions, the compiler judges six outright (GL-11, GL-15, GL-17, GL-20, GL-22, and GL-08 when both targets build) and two in part (GL-09, GL-19). Every condition but GL-18 has a test or a fixture behind it, but a fixture that proves the compiler's silence is not a detector: the twenty marked guidance or gap are unchecked, and no report should count them as checked (POIRE-TOPS §6).

### 4.2 Bezel

The triggers in §4.1 key on tokens in the diff, as the other languages' do, and need the same writer mode (POIRE-TOPS §7). Gleam's compiler is fast enough that `gleam build --warnings-as-errors` on each target belongs in the writer's loop already; the triggers are for the conditions it cannot see.

### 4.3 Routed to owners

There is no Gleam-TOPS PM, so these are notes for whoever starts it, and for the project owner:

1. **Candidate laws, each with a fixture ready.** `let assert` outside `main`, tests and startup (GL-02); `process.new_name` outside startup (GL-04); `actor.start` outside a child specification (GL-05); `list.append` inside a recursive function (GL-21); an `@external` bound to an OTP module with no shim (GL-01); `echo` in source (GL-19). Each is a token rule, and each has a counter-example in the `silent` fixture that the law's detector must fire on.
2. **The prognostic act has no tools.** Gleam has no coverage report, no CRAP and no mutation testing. A Gleam-TOPS would need at least coverage before it could set floors; Erlang's `cover` runs on the generated modules and would need mapping back to Gleam lines.
3. **A cached build drops the transitive-import warning.** Built a second time with nothing changed, a package reports its other warnings again but not "Transitive dependency imported". The lint proof clears each fixture's build output to work around it. Seen with Gleam 1.19.2; a candidate upstream report, not yet filed.
4. **`gleam_erlang` has no non-panicking send or call to a named subject.** `process.named` and a send are two steps with a gap between them (GL-06, GL-25). A `try_send` returning `Result` would close it; a candidate upstream request, not yet filed.
5. **The assessment's Gleam coverage table (§3.4) is wrong in two rows.** Row 1 says deprecation warnings cover stale APIs; they are errors (GL-11). The summary credits the compiler with `echo` leftovers; it says nothing (GL-19). The assessment is dated and stays as filed; this document corrects it.
6. **Gleam-TOPS stays held,** as POIRE-TOPS §10 and the assessment's §7 have it, until real Gleam code exists to gate. These exemplars do not count as that code; they show what the kit would hold an adopter to.

## 5. Appendix

### 5.1 Fixture map

| File | Conditions |
|---|---|
| `core/src/poire_core/wire.gleam` | GL-03, GL-10 (as the cure), GL-21, GL-28 |
| `core/src/poire_core/transfer.gleam` | GL-02, GL-03, GL-07, GL-09, GL-12 |
| `core/src/poire_core/access.gleam` | GL-14, GL-20 |
| `core/src/poire_core/fit.gleam` | GL-21, GL-28 |
| `core/src/poire_core/checkout.gleam` | GL-13 |
| `core/src/poire_core/env.gleam`, `poire_core_ffi.erl`, `poire_core_ffi.mjs` | GL-01, GL-08 |
| `otp/src/poire_otp/app.gleam` | GL-04, GL-05 |
| `otp/src/poire_otp/meter.gleam` | GL-05, GL-06, GL-25, GL-27 |
| `otp/src/poire_otp/retain.gleam` | GL-01, GL-23 |
| `otp/dev/poire_otp/bench.gleam` | GL-21, GL-26 |
| `fixtures/warned` | GL-09, GL-15, GL-17, GL-19, GL-20, GL-22 |
| `fixtures/silent` | GL-01 to GL-06, GL-10, GL-12 to GL-14, GL-16, GL-19, GL-21, GL-23, GL-24, GL-26, GL-27 |
| `fixtures/removed_api` | GL-11 |
| `fixtures/forged_opaque` | GL-03 |
| `fixtures/one_target` | GL-08 |
| `fixtures/deep_recursion` | GL-28 |

### 5.2 Changes from 0.1.0

The sketch's eight failure modes become 28 conditions. Its frame, ML minimalism over two runtimes, is kept and sharpened into the three doors: almost every condition the compiler cannot see enters by the external, the process or the other target. Its Part III `gleam.toml` and `AGENTS.md` rules are replaced by the gate in `.github/workflows/gleam.yml`, which this document cites and never restates.

| Flag | Resolution |
|---|---|
| L1 | `<<1, 0>>` now decodes to `TruncatedHeader`: a short version-1 header is matched before the version arm (`a_short_version_one_header_is_truncated_test`). Input that is not whole bytes gets an error of its own |
| L2 | `Frame` is opaque and `new` refuses a channel or a payload its 16-bit fields cannot hold, so `encode` cannot truncate. The roundtrip is tested at every boundary |
| L3 | The decoder fills a private `Unchecked` record; only `parse` builds the opaque `Transfer`, and the `forged_opaque` fixture proves no other module can |
| L4 | The meter says what supervision does: the process and its name return, the counts do not, and a send or call in the restart window crashes the caller. Tests prove each. `count` documents its panic; `hit` returns `Dropped` |
| L5 | Measured: `bit_array.concat([slice])` is not a copy. `binary:copy/1` is, bound privately behind a type that guarantees its precondition. Slices of 64 bytes or fewer were never the problem on OTP 29 |
| L6 | Each version claim checked against the Gleam changelogs and Hex: 1.19.0 (2026-10-05), `gleam_stdlib` 1.0.0 (2026-04-18), `echo` (1.9.0), bare `assert` (1.11.0), `export escript` (1.17.0) and `compile-package --no-dev` (1.19.0) hold. Two did not: the JavaScript safe-integer warning dates from 1.6.0, not 1.16; and no 1.18 change deprecated pipe captures, the redundant-capture warning being from 1.3.0 |

### 5.3 For 0.3

1. Exemplars for GL-18 and GL-24, if a form worth showing exists.
2. JavaScript timings for GL-21 and GL-26, to match the BEAM's.
3. The candidate laws in §4.3 written as a Gleam-TOPS draft, once there is Gleam code to gate.
4. The Bezel triggers in code.

Draft 0.2.0, filed 2026-11-28 by Claude Code for the owner's acceptance. The exemplars and their gate are in this repository, under `gleam/`. Read §0.4 first.
