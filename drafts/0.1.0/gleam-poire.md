> First-draft sketch, version 0.1.0, kept as filed. It is superseded where a 0.2 exists, and its examples carry the defects listed in [the 2026-11-27 assessment](../../assessments/2026-11-27-poire-tops.md) §4.

# **Autonomous Agents and the Craft of Gleam: Failure Modes & The POIRE Principles**

Each language in this series exposes a distinct blind spot in autonomous coding agents. Rust's borrow checker provokes greedy .clone() and Arc/Mutex symptom-patching; Go's permissive compiler masks runtime goroutine leaks and data races; TypeScript's structural type erasure invites unvalidated as casts across trust boundaries. Gleam introduces a fourth, deceptively subtle frontier: **radical ML minimalism over a dual-runtime actor substrate**.

Gleam combines a sound, Hindley-Milner static type system—with zero null, zero exceptions, zero implicit coercions, and mandatory pattern-match exhaustiveness—with an intentionally tiny surface grammar that omits typeclasses, traits, method overloading, macros, loops, and early return statements. At the same time, a single Gleam codebase compiles directly to **Erlang Abstract Forms** for the preemptive BEAM virtual machine and to **JavaScript** for Node.js, Deno, Bun, and browsers. When an agent approaches Gleam carrying priors from Elixir, Rust, OCaml, or TypeScript, two failure modes collide: it fights the absence of ad-hoc polymorphism and early returns with deeply nested case staircases or untyped @external FFI escape hatches, while simultaneously hallucinating pre-1.0 standard-library and OTP APIs that were redesigned on the path to Gleam v1.19, gleam\_stdlib v1.x, and gleam\_otp v1.x.

Pairing an autopsy of these failure modes with a constructive engineering standard, Part II adapts the **POIRE** framework—the exact five-letter dictionary anagram of E-P-I-O-R (**P**erformant, **O**ptimal, **I**diomatic, **R**efined, **E**legant)—to modern Gleam on OTP 28/29 and JavaScript.

## **Part I: Enumerating & Elucidating Coding Agents' Struggles with Gleam**

### **1\. Post-1.0 Ecosystem & Standard-Library Drift**

Although Gleam reached v1.0 in March 2024, its foundational libraries consolidated rapidly on the road to gleam\_stdlib v1.0 (April 2026\) and Gleam v1.19 (October 2026). Because open-source training corpora remain heavily weighted toward pre-2025 tutorials and repositories, agents routinely hallucinate removed modules and obsolete syntax:

* **Removed Standard-Library Modules:** Agents frequently import gleam/string\_builder, gleam/bytes\_builder, gleam/iterator, gleam/queue, and gleam/regex—all of which were deprecated and removed from gleam\_stdlib in favor of gleam/string\_tree, gleam/bytes\_tree, and the standalone Hex packages gleam\_yielder, gleam\_deque, and gleam\_regexp.  
* **Obsolete Dynamic Decoders:** Pre-2025 Gleam decoded untrusted data via arity-numbered combinators in gleam/dynamic (dynamic.decode3, dynamic.field). Modern Gleam separates Dynamic construction from decoding entirely via gleam/dynamic/decode (decode.field, decode.run, decode.success) composed with use expressions. Agents blending the two generate code that fails type resolution immediately.  
* **Deprecated Helpers & Syntax:** Agents still emit removed calls like result.then (replaced by result.try), string.trim\_left / drop\_left (replaced by string.trim\_start / drop\_start), and io.debug (superseded by the built-in echo debugging keyword introduced in Gleam v1.9). They also pull in heavy assertion wrappers where Gleam v1.11+ provides the native assert keyword, and emit underscore pipe-capture rewriting syntax deprecated in Gleam v1.18.

### **2\. Misreading** use **Expressions as Imperative Statements**

Gleam has no early return statement, no async/await keywords, and no monadic do\-notation. Instead, it unifies callback flattening—Result short-circuiting (result.try), guard clauses (bool.guard), JSON decoding (decode.field), HTTP middleware (wisp), and resource teardown—under a single syntactic construct: the use expression.

Mechanically, everything **below** a use line until the end of the enclosing { ... } block is rewritten into an anonymous continuation function passed as the final argument to the right-hand call. Agents trained on Rust's ? or Go's defer routinely misjudge this scope boundary:

* Placing use at the top of a function expecting a post-cleanup statement below it to execute *after* teardown, when in reality that trailing code runs *inside* the callback before cleanup completes.  
* Mixing incompatible callback return types across sequential use lines (for example, chaining a Result\-returning result.try directly into a wisp.Response\-returning middleware guard without mapping errors).  
* Abandoning use altogether after a single type error and generating 10-level rightward-drifting case staircases.

### **3\. Typed OTP Actor & Supervision Traps (**gleam\_otp **v1.x)**

Bringing compile-time type safety to Erlang's actor model requires replacing untyped Pid mailboxes with typed process.Subject(msg) channels. Agents conditioned on Elixir GenServers or pre-1.0 gleam\_otp fail in three critical ways:

* **Actor Builder Hallucinations:** Agents routinely call legacy actor.start(initial\_state, handler) signatures instead of gleam\_otp v1.x's builder pipeline (actor.new(state) piped into actor.on\_message(handler) and actor.start), or forget to extract the Subject from started.data on the returned actor.Started record.  
* **The** process.new\_name **Minting Bug:** To prevent untyped global atom collisions, gleam\_otp v1.x registers named processes and supervisors via typed process.Name(msg) values created by process.new\_name("prefix"). Agents repeatedly call process.new\_name("db\_pool") inside HTTP handlers assuming identical string arguments resolve to the same registered process—unaware that **every invocation of** process.new\_name **generates a distinct unique name**. Unless the Name token is minted once at application startup and threaded down through context, runtime lookups fail or panic.  
* **Single-Actor Serialization & Unsupervised Spawns:** Agents frequently wrap stateless pure computations or database pools inside a single custom actor, funneling thousands of concurrent BEAM requests through one sequential mailbox, or spawn bare actor.start workers detached from static\_supervisor and factory\_supervisor trees so crashes permanently orphan state.

### **4\.** @external **FFI Type Laundering & Dual-Target Drift**

Gleam's @external(erlang, "module", "fun") and @external(javascript, "./ffi.mjs", "fun") attributes allow seamless host interop, but the compiler trusts the declared Gleam signature unconditionally. Agents abuse @external much like TypeScript's as any:

* **Unchecked Host Return Shapes:** Declaring an Erlang FFI binding as returning String (UTF-8 binary on BEAM) when the underlying OTP function actually returns an Erlang charlist (linked list of codepoints), an atom, or a {ok, Value} \| {error, Reason} tuple—causing downstream pure Gleam case expressions to crash with CaseClause or badarg errors at runtime.  
* **Cross-Target Blindness:** Agents add @external(erlang, ...) functions in shared library modules without providing a matching @external(javascript, ...) implementation, breaking gleam build \--target javascript. Conversely, on the JavaScript target, agents forget that Gleam's Int maps to IEEE-754 double-precision floats (losing exact integer precision past 53 bits, a footgun Gleam v1.16+ flags with oversized Int warnings) or hardcode private JS class fields instead of using Gleam's formalized external data APIs and TypeScript variant-checking helpers (added in Gleam v1.13–v1.19).

### **5\. Fighting the Absence of Typeclasses, Traits, and Overloading**

Gleam intentionally omits ad-hoc polymorphism—there are no traits, typeclasses, interfaces, or implicit conversions. Even basic operators are monomorphic (\+ and \* operate strictly on Int; \+. and \*. operate strictly on Float), and conversion functions live in type-named modules (int.to\_string, float.to\_string).

Agents trained heavily on Rust or Haskell struggle to accept explicit monomorphism: they either hallucinate Rust-style impl blocks, over-engineer heavy record-of-closures "vtable dictionaries" for simple two-variant domain types, or convert typed Gleam structs into dynamic.Dynamic inside pure business logic (violating the standard library's explicit rule never to convert well-typed internal data into Dynamic).

### **6\. Persistent Data-Structure Complexity Traps ($O({n}^{2})$ Lists & String Copying)**

Because Gleam has no for or while loops, every iterative algorithm runs through list combinators or tail recursion over immutable data structures. Agents carrying imperative array habits routinely write quadratic bottlenecks:

* **Tail-Append on Linked Lists:** Gleam's List(a) is a singly linked cons-list. Agents building a list recursively frequently call list.append(acc, \[next\]) on every step ($O({n}^{2})$ allocations) instead of prepending in $O(1)$ (\[next, ..acc\]) and reversing once at termination with list.reverse(acc).  
* **Linear Length Checks & Non-Tail Recursion:** Agents write list.length(xs) \== 0 ($O(n)$ full list walk) instead of matching \[\] or calling list.is\_empty(xs) in $O(1)$, and emit non-tail-recursive accumulators (1 \+ count(rest)) that blow the call stack on large inputs—especially on JavaScript, where self-tail-calls compile into tight while loops while non-tail calls and mutual recursion still consume JS stack frames.  
* **Repeated Binary/String Concatenation:** Concatenating thousands of chunks with string concatenation in a fold copies buffers repeatedly instead of assembling $O(1)$ tree nodes via gleam/string\_tree (StringTree) and gleam/bytes\_tree (BytesTree), which map directly to zero-copy BEAM iolists.

### **7\.** let assert **Proliferation Over Total Error Threading**

Gleam provides let assert Ok(x) \= expr as a deliberate partial-match escape hatch for invariants known to hold outside the type system (such as compile-time static regexes or top-level boot configuration). When an agent modifies an inner helper to return Result(a, Err) and wants to avoid updating caller signatures, it sprays let assert Ok(...) inside HTTP handlers, parsers, and actor message loops. On JavaScript, an unhandled panic terminates the host event loop or rejects top-level promises; even on BEAM, crashing a stateful actor over routine invalid user input destroys valid state belonging to concurrent callers—violating OTP's sharp distinction between **expected domain errors** (Result) and **unexpected environmental faults** ("let it crash" supervision).

### **8\. Module-Boundary Encapsulation Leaks (**pub type **vs.** pub opaque type**)**

Gleam has no private struct fields; invariant enforcement happens strictly at the module boundary via pub opaque type, which exports the type identifier while hiding its variant constructors from every other module. Agents routinely declare validated domain types as plain pub type—allowing external callers to construct EmailAddress("not-an-email") directly—or cram ten unrelated domain types into a single types.gleam mega-module where every helper function has unrestricted raw constructor access to every sibling type.

## **Part II: The POIRE Principles of Masterful Gleam**

The **POIRE** standard aligns Gleam's Hindley-Milner type guarantees with BEAM's preemptive per-process heaps and modern JavaScript execution.

| Pillar | Core Engineering Dimension | Primary Gleam Idioms & Mechanisms | Agent Anti-Pattern Eliminated |
| :---- | :---- | :---- | :---- |
| **P — Performant** | BEAM iolist sympathy, tail-call loops, and zero-copy binary matching | StringTree / BytesTree, \[x, ..acc\] \+ list.reverse, BitArray sub-binary slicing, process-per-request parallelism | $O({n}^{2})$ list.append loops, string-copy churn, single-actor bottlenecks |
| **O — Optimal** | Per-process heap sharing, right-sized persistent structures, and lean builds | Small immutable messages, dict.Dict / gleam\_deque / gleam\_yielder, compile-package \--no-dev, escript bundles | List linear key scans, oversized copied actor payloads, dead transitive deps |
| **I — Idiomatic** | Subject-first pipelines, scoped use flattening, and modern Gleam v1.19 fluency | Pipe-first parameter order, use with result.try & bool.guard, label shorthands User(id:), echo & assert | Staircase case pyramids, removed string\_builder / dynamic.decodeN calls |
| **R — Refined** | Module-scoped opaque invariants, perimeter decoding, and supervised OTP trees | pub opaque type smart constructors, gleam/dynamic/decode, startup-minted process.Name, static\_supervisor | let assert on user input, process.new\_name re-creation bugs, untyped FFI casts |
| **E — Elegant** | Type-owning modules, explicit function parameters, and transparent control flow | One primary type per module, plain higher-order functions over mock traits, exhaustive tuple case matrices | types.gleam god-files, simulated OOP vtables, hidden side effects |

### **P — Performant: BEAM Sympathy, Tail-Call Loops, & Zero-Copy Binaries**

Performant Gleam cooperates directly with the BEAM virtual machine's native optimizations (and V8's loop compilation on JavaScript):

1. **Build Output Buffers with** StringTree **and** BytesTree**:** Whenever assembling HTML, SQL, JSON, logs, or wire frames across multiple steps, accumulate into string\_tree.StringTree or bytes\_tree.BytesTree. Appending or prepending to either tree runs in $O(1)$ time by allocating a tiny tree pointer without copying underlying byte buffers; on BEAM, BytesTree and StringTree pass directly to sockets and file descriptors as native iolists where the VM scatters/gathers writes in C.  
2. **Write Self-Tail-Recursive Accumulators with Cons Prepending:** Structure tight recursive loops so the recursive call is the **exact final expression** in every branch, accumulating list outputs in reverse via \[item, ..acc\] and calling list.reverse(acc) once in the base case. Both the Erlang compiler (consuming Gleam v1.19's Erlang Abstract Forms) and Gleam's JavaScript codegen lower direct tail recursion into constant-stack loops.  
3. **Slice Network & File Protocols Zero-Copy with** BitArray **Patterns:** Use declarative BitArray segment pattern matching (bytes-size(len), rest:bytes) rather than manual byte-index slicing. When matching sequential segments out of an incoming packet on BEAM, the runtime advances a match-context cursor and yields zero-copy sub-binary references into the original refc binary without allocating intermediate byte arrays.  
4. **Parallelize Stateless Work Across Processes, Not Inside One Actor:** On BEAM, every HTTP request (in mist / wisp) already executes in its own isolated, preemptively scheduled lightweight process. Keep stateless parsing, validation, and database queries as plain functions running directly in the caller's process; reserve gleam/otp/actor strictly for genuinely shared mutable state, rate-limit coordination, or long-lived socket multiplexing.

Code snippet

```

import gleam/bit_array
import gleam/bytes_tree.{type BytesTree}
import gleam/list

pub type Frame {
  Frame(channel: Int, payload: BitArray)
}

pub type WireError {
  TruncatedHeader
  TruncatedPayload(expected_bytes: Int)
  UnsupportedVersion(Int)
}

/// POIRE PATTERN (Performant):
/// - Zero-copy BEAM match-context cursor over BitArray segments
/// - Direct self-tail-recursion with O(1) cons prepend + terminal list.reverse
/// - Label shorthand syntax `Frame(channel:, payload:)`
pub fn decode_frames(packet: BitArray) -> Result(List(Frame), WireError) {
  decode_loop(packet, [])
}

fn decode_loop(
  remaining: BitArray,
  acc: List(Frame),
) -> Result(List(Frame), WireError) {
  case remaining {
    <<>> -> Ok(list.reverse(acc))
    <<
      1:size(8),
      channel:size(16),
      len:size(16),
      payload:bytes-size(len),
      rest:bytes,
    >> -> {
      let frame = Frame(channel:, payload:)
      decode_loop(rest, [frame, ..acc])
    }
    <<1:size(8), _:size(16), len:size(16), _:bytes>> ->
      Error(TruncatedPayload(expected_bytes: len))
    <<version:size(8), _:bytes>> -> Error(UnsupportedVersion(version))
    _ -> Error(TruncatedHeader)
  }
}

/// Assembles a multi-frame batch into an O(1)-append BytesTree (BEAM iolist)
/// without copying frame payloads in userspace.
pub fn encode_batch(frames: List(Frame)) -> BytesTree {
  use tree, Frame(channel:, payload:) <- list.fold(frames, bytes_tree.new())
  let len = bit_array.byte_size(payload)
  let header = <<1:size(8), channel:size(16), len:size(16)>>
  tree
  |> bytes_tree.append(header)
  |> bytes_tree.append(payload)
}

```

### **O — Optimal: Heap Sympathy, Right-Sized Collections, & Lean Artifacts**

Where *Performant* governs execution throughput, *Optimal* governs **memory topology across BEAM process heaps, asymptotic data-structure selection, and artifact footprint**:

1. **Keep Cross-Process Messages Compact (Respect BEAM Copy Semantics):** On BEAM, every actor owns an independent garbage-collected heap, and sending a message copies non-binary terms across process heaps—except for **reference-counted binaries exceeding 64 bytes**, which live on a shared global binary heap and pass by lightweight descriptor. Keep Subject(Message) payloads lean (passing compact IDs, small summary records, or BitArray / String slices exceeding 64 bytes rather than deep 50,000-node Dict trees), and be mindful not to retain tiny sub-slices of multi-megabyte packets in long-lived actor state without cloning via bit\_array.concat if the parent buffer must be freed.  
2. **Match Persistent Collections to Access Patterns:** Never use List(\#(k, v)) for repeated key lookups or FIFO queues:  
   * Use gleam/dict.Dict(k, v) (backed by native HAMT maps on Erlang and bucketed hash maps on JS) for key-value indexing.  
   * Use gleam\_deque.Deque(a) for $O(1)$ amortized double-ended FIFO work queues.  
   * Use gleam\_yielder.Yielder(a) when streaming lazy, potentially unbounded sequences without materializing intermediate lists in RAM.  
3. **Compare** StringTree **Values Correctly:** Never compare two StringTree instances with structural \== (which checks internal tree node layout and can return False for identical strings constructed in different chunks); always use string\_tree.is\_equal(a, b).  
4. **Ship Stripped Target Artifacts:** On BEAM, package standalone CLI tools with Gleam v1.17+'s gleam export escript or production OTP releases via gleam export erlang-shipment and gleam compile-package \--no-dev (added in Gleam v1.19) so dev\_dependencies never bloat production containers. On JavaScript, take advantage of Gleam's dead-code elimination, singleton constant lifting, and decision-tree case codegen to keep browser bundles tiny (particularly in Lustre frontends).

### **I — Idiomatic: Subject-First Pipelines,** use **Flattening, & Modern Fluency**

Idiomatic Gleam reads effortlessly from top to bottom because data flows linearly down the left margin without nested indentation traps:

1. **Design Every Public Function for the Pipe Operator (Subject First):** Place the primary data type of the module as the **first positional parameter** (pub fn insert(into ledger: Ledger, entry entry: Entry) \-\> Ledger), and attach descriptive external argument labels to remaining parameters. Callers can then chain transformations cleanly with the pipe operator without anonymous wrapper lambdas—especially important now that Gleam v1.18 deprecated implicit underscore pipe-capture syntax.  
2. **Flatten Happy Paths with** use**,** bool.guard**, and** result.try**:** Treat use as Gleam's structured "line of sight" tool. Combine use \<- bool.guard(when: ..., return: Error(...)) for precondition exits with use val \<- result.try(...) for fallible steps, enclosing intermediate use pipelines inside an explicit { ... } lexical block whenever cleanup or final transformation must run *after* the scoped continuation finishes.  
3. **Embrace Label Shorthands & Contextual** echo **/** assert**:** Use Gleam's label shorthand (User(id:, email:, role:)) in both record construction and case pattern destructuring to eliminate User(id: id, email: email) visual noise. During debugging, drop echo mid-pipeline (items \|\> list.filter(is\_active) \|\> echo \|\> summarize)—which prints source file, line number, and value before returning the value unchanged—and strip all echo and todo expressions before commit. Write concise, self-reporting unit tests with Gleam v1.11+'s native assert keyword (assert parse\_port("8080") \== Ok(8080)).

Code snippet

```

import gleam/bool
import gleam/dynamic/decode.{type Decoder}
import gleam/json
import gleam/result
import gleam/string

pub type TransferRequest {
  TransferRequest(from_account: String, to_account: String, cents: Int)
}

pub type IntakeError {
  InvalidJson(json.DecodeError)
  SameSourceAndDestination
  NonPositiveAmount(Int)
}

pub fn transfer_decoder() -> Decoder(TransferRequest) {
  use from_account <- decode.field("from_account", decode.string)
  use to_account <- decode.field("to_account", decode.string)
  use cents <- decode.field("cents", decode.int)
  decode.success(TransferRequest(from_account:, to_account:, cents:))
}

/// POIRE PATTERN (Idiomatic):
/// - Zero nested `case` pyramids: flat left-margin line of sight via `use`
/// - Modern `gleam/dynamic/decode` + `gleam_json` v3 `json.parse`
pub fn parse_transfer(payload: String) -> Result(TransferRequest, IntakeError) {
  use raw <- result.try(
    json.parse(from: payload, using: transfer_decoder())
    |> result.map_error(InvalidJson),
  )

  let from = string.trim(raw.from_account)
  let to = string.trim(raw.to_account)

  use <- bool.guard(when: from == to, return: Error(SameSourceAndDestination))
  use <- bool.guard(
    when: raw.cents <= 0,
    return: Error(NonPositiveAmount(raw.cents)),
  )

  Ok(TransferRequest(from_account: from, to_account: to, cents: raw.cents))
}

```

### **R — Refined: Opaque Smart Constructors, Perimeter Decoding, & Supervised OTP**

Refined Gleam combines ML type-driven domain modeling ("make illegal states unrepresentable") with battle-tested OTP fault tolerance:

1. **Enforce Domain Invariants via Module-Scoped** pub opaque type**:** Give validated primitives and stateful aggregates their own dedicated module (app/money.gleam, app/tenant\_id.gleam) exposing a pub opaque type alongside a fallible parse / new smart constructor returning Result and total read accessors (to\_int, to\_string). Because no external module can invoke the raw constructor, validated invariants hold everywhere in the program without redundant defensive checks.  
2. **Verify Every Untrusted & FFI Boundary via** gleam/dynamic/decode**:** Never trust external JSON, SQL driver rows, message-queue payloads, or loosely typed Erlang/JS FFI calls to match an assumed Gleam memory layout. Bind uncertain @external functions to return dynamic.Dynamic (or wrap JS try/catch exceptions cleanly into Result(a, String) inside a thin .mjs shim) and validate them immediately through a decode.Decoder(T). When authoring multi-target libraries, provide **both** @external(erlang, ...) and @external(javascript, ...) implementations verified in CI across both targets.  
3. **Anchor Stateful Actors in Named Supervision Trees:** Never spawn long-lived stateful actors in the wild. Mint process.Name(Message) tokens **once** in main() via process.new\_name, pass those Name handles explicitly into your supervision tree and HTTP context, register actors with actor.named(name), and attach workers under gleam/otp/static\_supervisor (or factory\_supervisor for dynamic child pools) using supervision.worker. If an actor crashes on an unexpected fault, the supervisor restarts it cleanly under the **same** process.Name, keeping every caller's named Subject valid across restarts without stale PIDs.

Code snippet

```

import gleam/dict.{type Dict}
import gleam/erlang/process.{type Name, type Subject}
import gleam/int
import gleam/otp/actor
import gleam/otp/static_supervisor as supervisor
import gleam/otp/supervision.{type ChildSpecification}
import gleam/result

/// Module-scoped opaque command protocol: external callers cannot forge messages
/// or bypass the public API functions below.
pub opaque type Message {
  RecordHit(tenant: String)
  GetHits(tenant: String, reply_to: Subject(Int))
}

/// Returns a supervised ChildSpecification registered under a startup-minted Name.
/// If this worker crashes, `static_supervisor` restarts it and rebinds `name`
/// automatically so callers holding `process.named_subject(name)` never break.
pub fn supervised(
  name: Name(Message),
) -> ChildSpecification(Subject(Message)) {
  supervision.worker(fn() {
    actor.new(dict.new())
    |> actor.named(name)
    |> actor.on_message(handle_message)
    |> actor.start
  })
}

pub fn record_hit(name: Name(Message), tenant: String) -> Nil {
  process.named_subject(name)
  |> process.send(RecordHit(tenant:))
}

pub fn get_hits(name: Name(Message), tenant: String) -> Int {
  process.named_subject(name)
  |> actor.call(waiting: 100, sending: fn(reply_to) {
    GetHits(tenant:, reply_to:)
  })
}

fn handle_message(
  counts: Dict(String, Int),
  msg: Message,
) -> actor.Next(Dict(String, Int), Message) {
  case msg {
    RecordHit(tenant:) -> {
      let current = counts |> dict.get(tenant) |> result.unwrap(0)
      counts
      |> dict.insert(tenant, current + 1)
      |> actor.continue
    }
    GetHits(tenant:, reply_to:) -> {
      let current = counts |> dict.get(tenant) |> result.unwrap(0)
      process.send(reply_to, current)
      actor.continue(counts)
    }
  }
}

/// Application root: mints unique `process.Name` ONCE and starts supervision tree.
pub fn start_app_tree() -> Result(
  #(actor.Started(supervisor.Supervisor), Name(Message)),
  actor.StartError,
) {
  let meter_name = process.new_name("rate_meter")
  use started <- result.map(
    supervisor.new(supervisor.OneForOne)
    |> supervisor.restart_tolerance(intensity: 5, period: 10)
    |> supervisor.add(supervised(meter_name))
    |> supervisor.start,
  )
  #(started, meter_name)
}

```

### **E — Elegant: Type-Owning Modules, Explicit Functions, & Total Clarity**

Gleam's greatest architectural strength is that there is nowhere for magic to hide—no macros rewriting ASTs, no implicit trait resolution, no operator overloading, and no ambient globals:

1. **Organize Around Data-Owning Modules, Not Technical Layers:** Structure packages around domain nouns (my\_app/order.gleam owning Order, my\_app/session.gleam owning Session), importing modules qualified (import my\_app/order.{type Order} so call sites read order.total\_cents(item)). Reserve my\_app/internal/... strictly for package-private implementation modules, which Gleam's language server hides from external autocompletion.  
2. **Inject Plain Functions Instead of Simulating OOP Interfaces:** When testing database or HTTP boundaries without typeclasses or mocking frameworks, pass a narrow function or small context record of 1–2 effect functions (fetch\_rates: fn(Currency) \-\> Result(Rates, ApiError)) into pure domain workflows. In production, pass the real pog or httpc implementation; in gleam test, pass an inline 2-line closure—zero mocks, zero ceremony.  
3. **Express Multi-Condition Logic as Exhaustive Tuple** case **Tables:** Instead of nested if/else chains, match a tuple of conditions (case user.role, resource.visibility, is\_owner { ... }) in a single flat case expression. Gleam's exhaustiveness checker proves at compile time that every combination of states is handled and flags any unreachable or redundant clause automatically.

## **Part III: Operationalizing POIRE for Coding Agents**

Gleam's compiler—especially with v1.19's fast Erlang Abstract Forms backend and fault-tolerant type analysis—is extraordinarily fast, giving coding agents sub-second verification loops when wired with strict build flags and explicit AGENTS.md guardrails:

1. **Enforce Zero-Warning Builds via** \--warnings-as-errors**:** Gleam has no separate third-party linter because rich static analysis lives directly inside the compiler: unused variables, unused recursive arguments, dead-code reference cycles, unreachable patterns, redundant comparisons, missing direct dependencies in gleam.toml, deprecated stdlib/pipe syntax, todo / echo leftovers, and oversized JavaScript integer literals all emit compiler warnings. Require agents to pass gleam build \--warnings-as-errors \--no-print-progress before completing any task.  
2. **Mandate Fast Dual-Target Inner Loops:**  
   * **During edits:** Run gleam check \--no-print-progress (which performs full Hindley-Milner type and exhaustiveness checking while skipping codegen for near-instant feedback). For cross-target packages, run both gleam check \--target erlang and gleam check \--target javascript.  
   * **Before completion:** Run gleam format \--check, gleam build \--warnings-as-errors, and gleam test (across both \--target erlang and \--target javascript \--runtime nodejs when targeting universal packages).  
3. **Keep** gleam.toml **Explicit & Direct:** Gleam warns whenever a module imports from a transitive dependency not declared directly in gleam.toml. Pin modern gleam\_stdlib, gleam\_otp, and gleam\_erlang v1+ series explicitly so agents cannot resolve legacy v0.x APIs:  
4. Ini, TOML

```

name = "my_service"
version = "1.0.0"
gleam = ">= 1.19.0"
target = "erlang"

[dependencies]
gleam_stdlib = ">= 1.2.0 and < 2.0.0"
gleam_erlang = ">= 1.0.0 and < 2.0.0"
gleam_otp = ">= 1.3.0 and < 2.0.0"
gleam_json = ">= 3.1.0 and < 4.0.0"

[dev-dependencies]
gleeunit = ">= 1.0.0 and < 2.0.0"

```

7.   
8. **Embed Hard Anti-Hallucination & Refactor Triggers in** AGENTS.md**:**  
   * **Stdlib Modernization Rules:** Explicitly forbid importing gleam/string\_builder, gleam/bytes\_builder, gleam/iterator, gleam/queue, gleam/regex, or dynamic.decode2/decode3; mandate gleam/string\_tree, gleam/bytes\_tree, gleam\_yielder, gleam\_deque, gleam\_regexp, and gleam/dynamic/decode.  
   * **Architectural Pause Triggers:** Require the agent to pause and refactor whenever it writes more than two nested case levels (flatten with use \+ result.try / bool.guard), writes let assert outside main() startup or test files, calls process.new\_name anywhere outside application initialization, calls list.append inside a recursive function, or introduces @external without wrapping untrusted outputs in a decode.Decoder.

