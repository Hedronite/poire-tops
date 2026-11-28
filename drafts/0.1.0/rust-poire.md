> First-draft sketch, version 0.1.0, kept as filed. It is superseded where a 0.2 exists, and its examples carry the defects listed in [the 2026-11-27 assessment](../../assessments/2026-11-27-poire-tops.md) §4.

# **Autonomous Agents and the Craft of Rust: Failure Modes & The POIRE Principles**

Rust presents a striking paradox for autonomous coding agents. On the surface, rustc looks like the ultimate cybernetic feedback loop: a strict, deterministic verifier that catches memory safety bugs, data races, and type mismatches before a binary ever executes. In practice, however, Rust's guarantees rely on **global architectural invariants**—acyclic ownership topologies, lifetime variance, thread-sendability across state machines, and aliasing discipline—whereas autoregressive language models default to **greedy local token patching**. When an agent treats borrow-checker errors as local syntax hurdles rather than feedback about flawed data topology, it produces code that compiles yet forfeits every performance and safety advantage Rust was built to provide.

To pair a diagnosis of these failure modes with a constructive engineering standard, Part II organizes the craft of high-caliber Rust around the five requested pillars—**Elegant, Performant, Idiomatic, Optimal, and Refined**—rearranged from the initials E-P-I-O-R into the anagrammatic acronym **POIRE**:

* **A Lexical Note on** E-P-I-O-R**:** Forming a word from initial letters is technically an acronym, and unscrambling the exact five letters E, P, I, O, R yields no five-letter word in standard Scrabble dictionaries, which top out at four-letter subsets such as RIPE, ROPE, PIER, PORE, REPO, and PERI. However, **POIRE** (*pwahr*) is a genuine five-letter entry in the Oxford English Dictionary—borrowed from French in 1801 for the wild pear or serviceberry—making **P**erformant, **O**ptimal, **I**diomatic, **R**efined, **E**legant the rare exact anagram of E-P-I-O-R that doubles as a dictionary-attested English noun.

## **Part I: Enumerating & Elucidating Coding Agents' Struggles with Rust**

### **1\. Greedy Symptom-Patching vs. Ownership Topology**

When a human systems engineer hits borrow-checker errors like E0382 (use of moved value), E0499 (multiple mutable borrows), or E0502 (immutable and mutable borrow conflict), the diagnostic is a signal to step back and ask *who actually owns this allocation and for how long*. Coding agents operate inside tight compile-repair loops that reward making red errors disappear in the fewest line edits.

Consequently, agents Reach for three local escape hatches that degrade architecture:

* **Defensive** .clone() **Proliferation:** Instead of passing borrowed slices (&\[T\], \&str) or refactoring call order, agents clone heap-allocated String, Vec, and HashMap instances inside hot loops, silently converting zero-copy pipelines into allocator bottlenecks.  
* **Interior-Mutability Sprawl (**Rc\<RefCell\<T\>\> **and** Arc\<Mutex\<T\>\>**):** Faced with cyclic graphs, observer callbacks, or parent-child backpointers, agents wrap individual nodes in reference-counted locks. With RefCell, compile-time borrow checks become runtime landmines that crash with BorrowMutError when call stacks re-enter the same node. With Arc\<Mutex\<T\>\>, agents introduce atomic reference-counting traffic, lock contention, and potential deadlocks where single-threaded ownership would have sufficed.  
* **Self-Referential Struct Loops:** Agents routinely attempt to store both an owned buffer (e.g., String or Vec\<u8\>) and parsed slices borrowing from that buffer inside the same struct. Because moving that struct in memory would invalidate its internal pointers, rustc rejects every lifetime annotation the agent invents—sending the agent into multi-turn hallucination loops with 'a parameters or broken Pin wrappers.

### **2\. Split-Borrow Blindness Across Method Boundaries**

Rust's borrow checker understands disjoint field borrows *within* a single function body (\&mut self.cache and \&self.config can coexist simultaneously), yet method signatures erase field-level granularity. Calling self.helper() where fn helper(\&mut self) borrows the **entire** self struct exclusively, blocking concurrent reads of every other field on self.

Agents struggle to trace this boundary limitation. Rather than factoring out a free helper function that borrows only \&mut self.cache and \&self.config, decomposing the struct into distinct sub-components, or using slice-splitting primitives like split\_at\_mut and disjoint mutable indexing (stabilized for slices and hash maps in Rust 1.86), agents copy entire fields out of self just to satisfy the method signature.

### **3\. Async State-Machine Blindness (**Send**, Blocking, and Cancellation)**

Under the hood, rustc compiles every async fn into an anonymous state-machine enum whose variants store all local variables that survive across an .await suspension point. Multi-threaded work-stealing executors like Tokio require spawned futures to implement Send so tasks can migrate between worker threads between polls.

Agents routinely stumble over three async invariants that do not exist in Go, TypeScript, or Python:

* **Non-**Send **Guards Across** .await**:** Holding a std::sync::MutexGuard, Rc, or raw pointer in scope across an .await makes the entire outer Future non-Send. Because the resulting E0277 error often surfaces up at tokio::spawn dozens of lines away from the offending variable, agents frequently misread the trace and switch blindly to tokio::sync::Mutex even for synchronous in-memory maps where scoping { let val \= lock.lock().unwrap().get(); } before the .await is faster and deadlock-free.  
* **Executor Starvation:** Agents call blocking file I/O (std::fs), synchronous HTTP clients, or CPU-heavy compression directly inside async tasks without tokio::task::spawn\_blocking, parking Tokio worker threads and spiking tail latencies across unrelated requests.  
* **Cancellation Unsafety in** tokio::select\!**:** In Rust, cancelling a future simply drops its state machine at its most recent .await point. Agents place multi-step stateful futures (such as reading length-prefixed frames into a local buffer before forwarding them) directly inside tokio::select\! arms; when another branch wins the race, the losing future is dropped mid-read, silently discarding bytes from the underlying stream.

### **4\. Edition Drift and Ecosystem Churn**

While Rust's core standard library maintains strict backward compatibility, language editions and foundational ecosystem crates evolve significantly faster than static pre-training corpora reflect:

* **Rust 2024 Edition Semantic Shifts:** Stabilized with Rust 1.85, the 2024 edition changed return-position impl Trait (RPIT) lifetime rules so opaque return types capture *all* in-scope type and lifetime parameters by default unless explicitly restricted with use\<...\> syntax. It also shortened temporary drop scopes inside if let expressions before else branches, outlawed references to static mut by default, required unsafe extern blocks, marked std::env::set\_var as unsafe, and enabled unsafe\_op\_in\_unsafe\_fn warnings by default. Agents mixing 2021-edition idioms (impl Trait \+ '\_ workarounds or bare env::set\_var in multi-threaded tests) with 2024-edition crates trigger immediate compiler diagnostics.  
* **Modern Feature Gaps:** Agents still frequently emit verbose nested if let pyramids instead of let chains (if let Some(a) \= x && let Ok(b) \= y), which stabilized on the 2024 edition in Rust 1.88, or pull in the \#\[async\_trait\] procedural macro (incurring a Box\<dyn Future\> heap allocation on every call) when native async methods in traits, AsyncFn closures (stabilized in 1.85), and modern axum 0.8+ handlers no longer require it. They also occasionally suggest discontinued runtimes like async-std instead of tokio or smol.

### **5\. Non-Local Trait Cascades, Variance, and Higher-Ranked Lifetimes**

When code leans heavily on generic associated types (GATs), trait-object safety (dyn Trait), or Higher-Ranked Trait Bounds (for\<'a\> Fn(&'a \[u8\]) \-\> Result\<&'a str, Error\>), type inference becomes non-local. Adding a single field or changing a closure's return borrow can violate lifetime invariance (&'a mut T is invariant over T) or break dyn compatibility across five downstream modules. Agents struggle to distinguish *where an error is reported* from *where the broken constraint originates*, often hallucinating redundant where clauses or PhantomData markers until trait bounds become unreadable.

### **6\. Procedural Macro Opacity and** \#\[cfg\] **Blind Spots**

Heavyweight Rust crates rely extensively on procedural and declarative macros (serde, sqlx, clap, tracing, pin\_project). Because an agent reads raw .rs source files rather than the post-expansion AST (cargo expand), subtle attribute typos or macro-hygiene collisions produce cryptic span errors pointing at a \#\[derive(...)\] header. Similarly, agents validating only the host target via cargo test routinely break code gated behind \#\[cfg(unix)\], \#\[cfg(windows)\], or non-default Cargo feature combinations.

### **7\. Unsound** unsafe **Escapes and Aliasing Violations**

Perhaps the most dangerous failure mode occurs when an agent uses unsafe to silence the borrow checker rather than to uphold an externally verified contract. Unlike C—where mutable pointers freely alias—Rust's Abstract Machine (modeled by Stacked Borrows and Tree Borrows) mandates that \&mut T is **strictly unique**: creating two aliasing mutable references, or even holding a dormant \&mut T across a read through a raw pointer derived from another root, constitutes immediate Undefined Behavior regardless of whether both pointers write simultaneously. Agents also routinely botch **unwind safety** in custom collections, leaving partially moved elements exposed to double-drop if a user-supplied closure panics mid-operation.

### **8\. Inner-Loop Compile Latency and Context Thrashing**

Rust's heavy reliance on generic monomorphization, LLVM optimization passes, and procedural macro compilation makes cargo test substantially slower than incremental loops in Go or Zig. When an agent runs full test builds after trivial edits—or ingests thousands of lines of multi-span rustc ASCII art without \--message-format=short—its context window fills with diagnostic noise, accelerating reasoning drift.

## **Part II: The POIRE Principles of Masterful Rust**

Each letter of **POIRE** targets a distinct engineering dimension—ensuring that runtime speed, structural footprint, native ergonomics, type-level rigor, and human readability reinforce rather than trade off against one another.

| Pillar | Core Engineering Dimension | Primary Rust Idioms & Mechanisms | Agent Anti-Pattern Eliminated |
| :---- | :---- | :---- | :---- |
| **P — Performant** | Hardware sympathy, throughput, and predictable tail latency | Flat Vec arenas, SmallVec, Cow\<'a, str\>, pre-sized buffers, zero-copy slices, iterator vectorization | Heap churn from .clone(), pointer-chasing Rc graphs, lock contention |
| **O — Optimal** | Asymptotic complexity, byte-level layout, binary size, and compile speed | Niche optimization (NonZero\*), field alignment ordering, Box\<\[T\]\>, const tables, polymorphized inner functions | Padded structs, monomorphization code bloat, runtime re-computation |
| **I — Idiomatic** | Alignment with ownership semantics and std ecosystem conventions | Borrowed parameter views (&\[T\], impl AsRef\<Path\>), From/TryFrom, let ... else, thiserror / anyhow split | Fighting the borrow checker, stringly-typed errors, Java/OOP inheritance |
| **R — Refined** | Type-level invariants, concurrency resilience, and unsafe soundness | Newtypes, typestate machines, \#\[must\_use\], actor message passing, Miri-verified // SAFETY: proofs | Boolean-flag soup, tokio::select\! data loss, unsound raw-pointer casts |
| **E — Elegant** | Conceptual minimalism, orthogonal composition, and clarity | Combinator pipelines (Option/Result/Iterator), narrow traits, data-driven match exhaustiveness | God-traits, inscrutable macro\_rules\! wizardry, deeply nested control flow |

### **P — Performant: Hardware Sympathy & Mechanical Execution**

Performant Rust treats memory hierarchy and allocator traffic as first-class design inputs rather than late-stage profiling afterthoughts:

1. **Flat Typed-Index Arenas Over Pointer Graphs:** Store graph nodes, AST elements, or ECS entities contiguously inside a Vec\<Node\> (or a generational arena like slotmap) and reference peers via compact 32-bit newtype indices (struct NodeId(u32);). Sequential layout keeps hot loops inside L1/L2 CPU caches, halves pointer width on 64-bit targets, and completely sidesteps cyclic lifetime conflicts.  
2. **Amortize and Reuse Allocations:** Size collections upfront with Vec::with\_capacity and String::with\_capacity. In request-processing or streaming loops, hoist scratch buffers outside the loop and call .clear()—which resets len to zero in $O(1)$ time while retaining allocated heap capacity—rather than allocating and dropping a fresh Vec per iteration.  
3. **Borrow By Default, Allocate On Mutation (**Cow**):** Use zero-copy subslices (&\[u8\], \&str) throughout parsing and validation layers. When a function *usually* returns input unchanged (such as URL decoding or string normalization) and allocates only on rare escape sequences, return std::borrow::Cow\<'a, str\>.  
4. **Exploit Iterator Bounds-Check Elision:** Prefer slice iterators (slice.iter().zip(other).map(...)) and chunks\_exact over manual for i in 0..slice.len() indexing. Exact-size iterators hand LLVM proven loop invariants, eliminating per-element bounds checks and enabling automatic SIMD vectorization.

Rust

```

/// ANTI-PATTERN: Agent-generated pointer graph with Rc<RefCell<...>> and heap churn
// struct BadNode { children: Vec<Rc<RefCell<BadNode>>>, label: String }

/// POIRE PATTERN (Performant + Idiomatic): Cache-local arena with 32-bit typed handles
#[derive(Copy, Clone, Debug, PartialEq, Eq, Hash)]
pub struct NodeId(u32);

pub struct Node {
    pub parent: Option<NodeId>,
    pub first_child: Option<NodeId>,
    pub next_sibling: Option<NodeId>,
    pub weight: f32,
}

#[derive(Default)]
pub struct TreeArena {
    nodes: Vec<Node>,
}

impl TreeArena {
    pub fn with_capacity(cap: usize) -> Self {
        Self { nodes: Vec::with_capacity(cap) }
    }

    pub fn insert(&mut self, parent: Option<NodeId>, weight: f32) -> NodeId {
        let id = NodeId(u32::try_from(self.nodes.len()).expect("arena capacity exceeded"));
        let next_sibling = parent.and_then(|p| self.nodes[p.0 as usize].first_child);
        self.nodes.push(Node { parent, first_child: None, next_sibling, weight });
        if let Some(p) = parent {
            self.nodes[p.0 as usize].first_child = Some(id);
        }
        id
    }

    /// Contiguous linear scan: L1-cache friendly, zero atomic/RefCell overhead, SIMD-ready
    pub fn total_weight(&self) -> f32 {
        self.nodes.iter().map(|n| n.weight).sum()
    }
}

```

### **O — Optimal: Layout, Asymptotics, & Compile-Time Efficiency**

Where *Performant* focuses on raw execution speed, *Optimal* governs **resource minimalness across space, binary size, and compilation cost**:

1. **Exploit Niche Optimization & Tight Struct Layouts:** Rust's compiler automatically packs invalid bit patterns ("niches") into enum discriminants. Wrapping an index or identifier in NonZeroU32 or NonZeroUsize makes Option\<NonZeroU32\> occupy **4 bytes instead of 8**. Similarly, keep enum variants balanced in size: if one rare error or AST variant holds a 256-byte struct while ten common variants hold 8 bytes, box the oversized payload (Box\<LargeErrorDetail\>) so every value on the stack shrinks from 264 bytes to 16 bytes.  
2. **Shed Unused Capacity Words (**Box\<\[T\]\> **and** Arc\<str\>**):** A Vec\<T\> or String carries three machine words (ptr, len, capacity \= 24 bytes on 64-bit systems). Once an immutable configuration table, lookup slice, or interned identifier will never grow again, convert it into Box\<\[T\]\> or Arc\<str\> (two words \= 16 bytes), saving 33% metadata overhead across millions of long-lived entries and avoiding double indirection (Arc\<String\> chases two pointers; Arc\<str\> places header and UTF-8 bytes in a single allocation).  
3. **Shift Deterministic Work to** const**:** Compute CRC lookup tables, static state transitions, and fixed bitmasks inside const fn blocks and static items so they bake directly into the binary's .rodata segment with zero startup latency.  
4. **Defeat Monomorphization Bloat (Polymorphization):** Generic parameters like impl AsRef\<Path\> or impl Into\<String\> duplicate the entire function body in machine code for every concrete caller type (\&str, String, PathBuf, \&Path), bloating instruction caches and compile times. Keep generic entrypoints as one-line shims that delegate immediately to a non-generic inner function:

Rust

```

use std::io;
use std::path::Path;

/// Public API is ergonomic for callers (&str, PathBuf, &Path)...
#[inline]
pub fn load_manifest(path: impl AsRef<Path>) -> io::Result<Box<[u8]>> {
    // ...while the heavy implementation compiles into machine code exactly ONCE.
    fn inner(path: &Path) -> io::Result<Box<[u8]>> {
        let bytes = std::fs::read(path)?;
        Ok(bytes.into_boxed_slice())
    }
    inner(path.as_ref())
}

```

### **I — Idiomatic: Ownership Harmony & Ecosystem Fluency**

Idiomatic Rust reads naturally to any experienced Rustacean because it leans into the standard library's vocabulary traits and ownership flow:

1. **Acyclic Data Flow (Borrow Down, Return Owned Up):** Structure subsystems as directed acyclic pipelines. Functions that inspect data should accept the most general borrowed view (\&str instead of \&String, &\[T\] instead of \&Vec\<T\>) and return newly constructed values or borrows tied cleanly to input lifetimes.  
2. **Flatten Control Flow with** let ... else **and** let **Chains:** Eliminate rightward indentation drift ("arrow code") by handling refutable patterns at the top of scopes with let Some(conn) \= pool.get() else { return Err(Error::PoolExhausted); };, and combine multi-condition guards cleanly with && let chains in Rust 2024+ crates.  
3. **Implement Standard Conversion & Ergonomic Traits:** Express infallible value conversions with From\<T\> (which provides Into\<U\> automatically via blanket implementation) and fallible parsing/validation with TryFrom\<T\> and FromStr. Reserve Deref strictly for genuine smart-pointer wrappers—never abuse Deref to simulate OOP class inheritance.  
4. **Stratify Library vs. Application Errors:** Libraries should expose structured, matchable error enums implementing core::error::Error (via thiserror) so callers can branch programmatically on recoverable conditions (e.g., retry on rate-limit, abort on bad credentials). Top-level binaries, CLIs, and request handlers should wrap failures with rich operational context (.context("failed to read TLS certificate from /etc/app/cert.pem")) using anyhow or eyre, reserving panic\!, .unwrap(), and .expect() strictly for tests or proven internal invariants.

### **R — Refined: Type-Level Precision, Concurrency Discipline, & Soundness**

Refined Rust treats edge cases, evolutionary stability, and concurrency boundaries with surgical rigor:

1. **Make Invalid States Unrepresentable (Newtypes & Typestate):** Never pass bare (u64, u64, bool) argument lists where UserId and OrgId can be transposed silently. Wrap primitives in zero-cost \#\[repr(transparent)\] newtypes (pub struct UserId(NonZeroU64);) whose constructors enforce validity once at the boundary ("parse, don't validate"). For multi-phase protocols (such as unauthenticated vs. authenticated network sessions or builder pipelines), encode state transitions via zero-sized PhantomData marker types so calling .send\_frame() before .handshake() is a compile-time error rather than a runtime check.  
2. **Prefer Message-Passing Actors Over Shared Async Locks:** Instead of scattering Arc\<Mutex\<State\>\> across dozens of concurrent tasks, spawn a dedicated owner task that holds State exclusively on its local stack and communicates over bounded tokio::sync::mpsc and oneshot channels. Bounded channels provide natural backpressure, eliminate lock-order deadlocks, and isolate state mutations cleanly from tokio::select\! cancellation hazards.  
3. **Harden Public APIs for SemVer Evolution:** Mark critical return types (custom guards, builders, capability tokens) with \#\[must\_use\] so callers cannot silently drop results. Annotate public error and configuration enums/structs with \#\[non\_exhaustive\] when future variants or fields are expected without a breaking major release.  
4. **Quarantine and Prove Every** unsafe **Block:** Keep unsafe confined inside tiny private modules that expose 100% safe public wrappers. Enable unsafe\_op\_in\_unsafe\_fn (standard in Rust 2024\) so unsafe fn bodies still require explicit, narrow unsafe { ... } blocks around the exact raw operations, precede every block with a // SAFETY: comment enumerating each precondition, and run cargo \+nightly miri test in CI to detect Stacked/Tree Borrows violations, uninitialized reads, and memory leaks.

Rust

```

use std::marker::PhantomData;

pub struct Unverified;
pub struct Verified;

/// POIRE PATTERN (Refined): Zero-cost typestate prevents using unverified payloads
pub struct WebhookPayload<State = Unverified> {
    raw_body: Box<[u8]>,
    _state: PhantomData<State>,
}

impl WebhookPayload<Unverified> {
    pub fn new(raw_body: Vec<u8>) -> Self {
        Self { raw_body: raw_body.into_boxed_slice(), _state: PhantomData }
    }

    pub fn verify_hmac(self, expected_sig: &[u8], compute_mac: fn(&[u8]) -> [u8; 32]) -> Result<WebhookPayload<Verified>, &'static str> {
        let actual = compute_mac(&self.raw_body);
        if actual.as_slice() == expected_sig {
            Ok(WebhookPayload { raw_body: self.raw_body, _state: PhantomData })
        } else {
            Err("invalid webhook signature")
        }
    }
}

impl WebhookPayload<Verified> {
    /// Impossible to call at compile time unless `verify_hmac` succeeded
    #[must_use]
    pub fn body(&self) -> &[u8] {
        &self.raw_body
    }
}

```

### **E — Elegant: Conceptual Clarity, Composability, & Minimalism**

Elegance in Rust is **not** type-system gymnastics or dense macro metaprogramming; it is the point where code is so direct and orthogonal that nothing remains to remove:

1. **Small Orthogonal Traits Over Deep Hierarchies:** Model capabilities after std::io::Read and std::io::Write—single-responsibility traits with one required method and rich default combinators—rather than monolithic 15-method "service" traits that require heavy mocking frameworks to test.  
2. **Declarative Combinators Over Mutable Accumulators:** Express transformations as pure expressions (Option::and\_then, Result::map\_err, Iterator::filter\_map, exhaustive match expressions returning values directly into let bindings). Eliminating let mut result \= ... variables prevents temporal coupling and lets the reader verify data flow in a single pass.  
3. **Rule of Least Power for Macros:** Reach for plain functions first, generics second, declarative macro\_rules\! third (strictly to eliminate repetitive trait boilerplate across primitive types), and procedural macros last. Code that looks like ordinary Rust is transparent to humans, IDEs (rust-analyzer), debuggers, and coding agents alike.

## **Part III: Operationalizing POIRE for Coding Agents**

To prevent coding agents from regressing into symptom-patching loops, encode POIRE invariants directly into the repository's compiler gates and agent instructions (AGENTS.md / CLAUDE.md):

1. **Enforce Architectural Lints in** Cargo.toml**:** Compiler errors steer agents far more reliably than prose prompts. Configure workspace-level Clippy lints to block common agent shortcuts before a task can finish:  
2. Ini, TOML

```

[workspace.lints.rust]
unsafe_op_in_unsafe_fn = "deny"
unused_must_use = "deny"

[workspace.lints.clippy]
unwrap_used = "deny"
expect_used = "warn"
dbg_macro = "deny"
todo = "deny"
undocumented_unsafe_blocks = "deny"
cloned_instead_of_copied = "warn"
needless_pass_by_value = "warn"
large_enum_variant = "warn"
rc_buffer = "warn"

```

5.   
6. **Mandate Fast, Low-Noise Verification Loops:** Instruct agents to iterate with cargo check \--workspace \--all-targets \--message-format=short during edits (cutting compile latency and token usage dramatically), run targeted unit tests (cargo test \-p \<crate\> \<test\_name\>) for behavioral verification, and run cargo clippy \--workspace \--all-targets \--all-features \-- \-D warnings as the final gate.  
7. **Establish Explicit Refactor Triggers in** AGENTS.md**:** Require the agent to pause and redesign data ownership—using typed-index arenas, split free functions, or mpsc actor channels—whenever it is tempted to introduce Rc\<RefCell\<T\>\>, add a second Arc\<Mutex\<T\>\> in the same module, hold a lock guard in an async fn, or write .clone() inside a loop.

