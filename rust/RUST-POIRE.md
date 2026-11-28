---
title: "Rust-POIRE"
subtitle: "Diagnosis, prognosis and cure for Rust that agents write"
type: foundry-doc
status: draft
version: 0.2.0
supersedes: "Rust-POIRE sketch, 0.1.0 (2026-11-27)"
domain: foundry
created: "2026-11-27"
updated: "2026-11-27"
owner: "Hedronite"
author: "Claude Code"
acceptance: human
tags: [poire, poire-tops, rust, rust-tops]
---

# Rust-POIRE 0.2

*Diagnosis, prognosis and cure for Rust that agents write.*

`rustc` checks properties that belong to the whole program: who owns each value, how long each borrow lives, which data may cross a thread. It reports each violation at one line. An agent in a compile-repair loop treats that line as the problem and changes it until the error goes away. It adds `.clone()`, wraps a value in `Rc<RefCell<_>>`, or reaches for `unsafe`. The error clears. The design that caused it stays.

Call this **treating the fever**. A borrow error is a fever: an honest symptom of a deeper condition in the ownership design. Bringing the fever down without finding the infection leaves code that compiles and has given up what Rust was chosen for. Most of the conditions below are a fever treated this way. The rest are conditions Rust's compiler never sees at all.

This document follows [POIRE-TOPS](../POIRE-TOPS.md): diagnosis, prognosis, cure, then prevention and enforcement. It rebuilds the 0.1.0 sketch. What the sketch got right is kept. Every flag in [the 2026-11-27 assessment](../assessments/2026-11-27-poire-tops.md) §4.1 is resolved (§5.2). Every code block is an excerpt from a crate that passes its Rust-TOPS gate.

## 0. Front

### 0.1 Floors

| Item | Version |
|---|---|
| Toolchain | `rustc` 1.99.1, from the kit's `rust-toolchain.toml` |
| Edition | 2024 |
| Libraries in the exemplars | `tokio` 1.54 (`io-util`, `macros`, `rt`, `sync`), `hmac` 0.13, `sha2` 0.11, `zeroize` 1.9; `proptest` 1 for tests |
| Kit | Rust-TOPS protocol 1.5.0; `cargo-tops` 0.5.0 built from `Hedronite/rust-tops` `main` at `76e60a2` |
| Class | `library-util`, `enforce: hard` |

### 0.2 The exemplar crate

The exemplars live in this repository at `rust/exemplars/`, as the crate `poire-rust`, a workspace of its own. Rust-TOPS gates them from `.github/workflows/rust.yml`, which is the kit's own drop-in `tops-gate` job with `cargo-tops` built from `Hedronite/rust-tops` at a pinned commit. The kit is the gate and owns the configuration; this repository holds the code (POIRE-TOPS §11). They were first written as `poire/rust/` inside the kit (rust-tops#73) and moved here on 2026-11-28.

Their directory is not called `examples/`. `cargo-llvm-cov` leaves files under `examples/` out of its report by default, so a crate placed there is invisible to the coverage floors and to CRAP, which reads coverage. In the kit, the gate reported "no production file of this crate is in the coverage report" until the crate moved out of `examples/`.

The move into this repository found a second fault. `cargo-tops` writes the mutation layer's diff with `git diff` from the root of the repository, so for a crate below the root the diff names none of the crate's files as the crate sees them: cargo-mutants judged no mutant, and the layer passed (0 caught, 0 missed, in 0.07 s). The workflow therefore runs the gate on a copy of the crate in a repository of its own, with an empty base commit, so that mutation judges every line on every run, and it fails the job if mutation judged nothing (§4.3).

Each module holds the healthy form of one or more conditions. `counter.rs` holds the counter-examples. Each counter-example that a lint can see carries `#[expect(lint, reason)]`. If the lint stops firing, `unfulfilled_lint_expectations` fails the build under `-D warnings`. That proves the detector this document names is live, and keeps proving it after every toolchain bump.

**Conventions.** A fenced code block in this document is an excerpt from the crate, with its file named above it. Inline code is vocabulary: a name, a type, an expression, not an exemplar.

### 0.3 Evidence of record

Run on an aarch64 macOS build host, 2026-11-28, on a copy of `rust/exemplars/` in a repository of its own with an empty base commit, as the workflow runs it, with tools matching `rust-tops.lock` and `cargo-tops` built from `Hedronite/rust-tops` at `76e60a2`. The figures are those of the first run, of 2026-11-27, inside the kit, line for line:

```text
cargo tops gate --max-tier 1 --base HEAD~1    exit 0, enforce: hard
  static-lint pass   unit pass   doc pass   integration pass   coverage pass
  crap pass          mutation pass          property pass      security-advisory pass
coverage   lines 98.8%   regions 97.6%   functions 96.8%   every file at or above 90%
crap       every function at or below 6
mutation   148 mutants: 111 caught, 0 missed, 0 timeouts, 37 unviable
tests      34 (2 of them proptest properties), 2 compile_fail doc tests
counters   12 counter-examples, 14 lint expectations, all fulfilled
```

The workflow repeats this run on every change to the crate, on GitHub's `ubuntu-latest` runner.

To reproduce, with the tools in `rust-tops.lock` on `PATH`, from a copy of `rust/exemplars/` in a repository of its own:

```text
git init && git commit --allow-empty -m base && git add -A && git commit -m crate
cargo tops check
cargo tops gate --max-tier 1 --base HEAD~1
```

### 0.4 What the gate caught while this was written

The exemplars did not pass on the first run. Five conditions in the author's own first draft were caught, and each is now fixed:

1. A doc comment claimed the prepared HMAC state is wiped on drop. A test asserting `ZeroizeOnDrop` for `Hmac<Sha256>` did not compile: `hmac` 0.13 does not implement it. The key now stores its secret in `Zeroizing<Box<[u8]>>`, and the doc says exactly what is and is not wiped.
2. A counter-example for `clippy::rc_buffer` put `Arc<String>` in a public field. The lint did not fire, because `avoid-breaking-exported-api` exempts public API, and the unfulfilled expectation failed the build. The field is now private.
3. The first mutation run left 42 mutants alive. 28 were in the untested counter-examples. The rest showed that the `MAX_FRAME` boundary, every `Display` text, the secret-hiding `Debug` and `Tree::is_empty` had no test that cared. Tests were added until none survived.
4. One test input made two counts equal by chance (`[1, 2, 4, 5]` has two evens and two odds), so swapping `==` for `!=` changed nothing. The input changed.
5. `cache.rs` sat at 73% line coverage: the poison-recovery branch had never run. A test now poisons the lock from a panicking thread.

Every one of the five was a POIRE condition written by an author who knew POIRE: two claims made without evidence, one unproven detector, and two gaps in the tests. The gate found all five. That is the case for POIRE-TOPS in one paragraph.

## 1. Diagnosis

29 conditions, grouped by pillar in precedence order (POIRE-TOPS §3): Refined, Idiomatic, Elegant, Optimal, Performant. Each has a `PX` parent where one fits. *Cause* names why an agent in particular produces it.

### 1.1 Refined

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| RS-01 | `unsafe` to silence the checker | deficiency | PX-01 | `unsafe` added beside a borrow-error fix; `&T` cast to `&mut T`; lifetimes transmuted; no `// SAFETY:` comment | The repair loop rewards making E0499 and E0502 vanish in the fewest edits |
| RS-02 | Panic on input | deficiency | PX-01 | `.unwrap()`, `.expect()` or `v[i]` on values that came from outside | Shortest path to compiling once a function becomes fallible |
| RS-03 | Primitive soup | deficiency | none | `(u64, u64, bool)` signatures; boolean mode flags; states held in strings | Training corpora from dynamic languages; least typing |
| RS-04 | Guard across `.await` | deficiency | none | A `std::sync::MutexGuard`, `RefCell` borrow or `Rc` alive across `.await`; a switch to `tokio::sync::Mutex` to quiet E0277 | E0277 surfaces at `tokio::spawn`, far from the guard that caused it |
| RS-05 | Cancellation-unsafe read | deficiency | none | Multi-step reads (`read_exact`, a header then a body) inside a `select!` arm | Cancellation in Rust is a silent drop; nothing in the signature says so |
| RS-06 | Detached task | deficiency | PX-02 | `tokio::spawn` whose `JoinHandle` is dropped; no shutdown path | Spawning compiles and works on the happy path |
| RS-07 | Timing-leaky compare | deficiency | none | `==` on a MAC, token, signature or password hash | `==` is the obvious comparison |
| RS-08 | Unseen `cfg` | deficiency | none | `#[cfg(unix)]`, `#[cfg(feature = ...)]` code that CI never builds | The agent verifies the host target and the default features |
| RS-09 | Unsealed public API | deficiency | none | Public enums without `#[non_exhaustive]` where growth is expected; guards and builders without `#[must_use]` | Nothing fails until the next release |
| RS-10 | Type theatre | excess | PX-10 | Walls of `for<'a>` bounds; `PhantomData` added until it compiles; typestate for two states and one transition | Bounds are stacked until the error moves out of view |

### 1.2 Idiomatic

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| RS-11 | Object-graph transplant | deficiency | PX-03 | `Rc<RefCell<Node>>` children, `Weak` parents, `BorrowMutError` at run time | Pointer-graph habits from garbage-collected languages |
| RS-12 | Defensive clone | deficiency | PX-03 | `.clone()` just before a call that only reads; clones inside loops | Copying is how a GC language makes a value safe to use |
| RS-13 | Owned-parameter habit | deficiency | PX-03 | `&String`, `&Vec<T>`, `String` taken by value and only read | The parameter type mirrors the caller's variable |
| RS-14 | Stale floor | deficiency | PX-04 | Nested `if let` pyramids where `let ... else` fits; `#[async_trait]` where native `async fn` in traits suffices (1.75); `lazy_static!` or `once_cell` where `LazyLock` (1.80) or `OnceLock` (1.70) suffice; `impl Trait + '_` written for edition 2024 | Training data predates the floor |
| RS-15 | Split-borrow copying | deficiency | none | Fields copied out of `self` so that a `&mut self` helper can be called | A method signature borrows all of `self`; the agent does not see the borrow is wider than it needs |
| RS-16 | Stringly errors | deficiency | none | `Result<_, String>`, `&'static str` or `Box<dyn Error>` from a library; error enums with no `source()` | Strings compile everywhere |
| RS-17 | `Deref` inheritance | deficiency | PX-03 | `impl Deref` on a wrapper that is not a smart pointer, to forward the inner type's methods | Class inheritance, transplanted |

### 1.3 Elegant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| RS-18 | Ceremony | deficiency | PX-05 | A trait with one impl; a builder for one call site; generics kept "for flexibility" | Enterprise patterns in the training data |
| RS-19 | Arrow code | deficiency | none | Nesting four deep; index loops where an iterator states the job; mutable accumulators | Each repair adds a branch where the error was |
| RS-20 | Macro first | deficiency | none | `macro_rules!` where a function or a generic would do; a proc-macro for one site | Macros make an error go away without a type |
| RS-21 | Scar | excess | PX-06 | Functions named `*_part_1` or `helper2`; extractions that exist only to lower CRAP | A metric was obeyed instead of the domain |

### 1.4 Optimal

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| RS-22 | Quadratic accumulation | deficiency | PX-07 | `.collect::<Vec<_>>()` only to count or iterate again; `insert(0, _)` in a loop; clone-and-push accumulators | Each step is written without the whole loop in view |
| RS-23 | Unbounded ingress | deficiency | PX-08 | `read_to_end` on untrusted input; length prefixes trusted; unbounded channels; a task per item | Bounds are invisible on the happy path |
| RS-24 | Wasteful layout | deficiency | none | One huge variant sizing a whole enum; `Option<u32>` where a niche fits; `Vec` or `String` for data that never grows; `Arc<String>` | Layout costs nothing to write and is never seen in review |
| RS-25 | Monomorphization bloat | deficiency | none | A long body behind `impl AsRef<Path>` or `impl Into<String>` | Generic parameters look free |
| RS-26 | Speculative performance | excess | PX-09 | Arenas, `SmallVec`, custom hashers, `unsafe` or SIMD where no hot path is declared | The sketch's own P and O sections, read as defaults |

### 1.5 Performant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| RS-27 | Allocation churn on a hot path | deficiency | none | `format!` inside a loop; a fresh `Vec` per iteration; `String` returned where `&str` or `Cow` fits | Allocation is silent in Rust source |
| RS-28 | Executor starvation | deficiency | none | `std::fs`, `std::thread::sleep`, a blocking client or CPU-heavy work inside `async fn` | The code compiles and is fast in a test with one task |
| RS-29 | Lock contention | deficiency | none | A lock held across slow synchronous work; one lock for unrelated data | The lock is placed where the borrow error was |

## 2. Prognosis

What each condition becomes if left, the TOPS signal that forecasts it, and where it matters most. A signal marked *none* is a gap; §4 says who owns it.

| id | If left | Forecast by | Matters most in |
|---|---|---|---|
| RS-01 | Undefined behavior that the tests pass over, until an optimizer or a new compiler exposes it | Miri (tier 3), the A8 safety-comment rule, Kani on kernels | `unsafe-kernel`, `ffi-bridge` |
| RS-02 | A panic on malformed input: a denial of service on any public parser | Fuzz smoke (tier 3); uncovered `Err` arms raise CRAP; survivors on error paths | `parser-codec`, `binary-service` |
| RS-03 | Transposed ids pass review and tests; data lands with the wrong tenant | `fn_params_excessive_bools` for flags; otherwise none | `library-core` APIs |
| RS-04 | A future that cannot be spawned, or, after the `tokio::sync::Mutex` swap, one lock held across a slow fetch for every caller | Clippy at tier 0 | `binary-service` |
| RS-05 | Silent data loss and torn frames under timeouts and load | None by default; a property over split points, as in §3.1 | Network codecs |
| RS-06 | Work that outlives shutdown, or is lost or repeated on restart | None | Services with background work |
| RS-07 | A timing side channel on authentication | H-17 `constant_time_tag_cmp`, in the laws layer | Anything that verifies a secret |
| RS-08 | Code that fails to build, or misbehaves, on a target or feature set CI skips | H-05, H-45, H-48; the class CI matrix | Cross-platform crates |
| RS-09 | Every added variant is a breaking release; dropped guards are silent | `exhaustive_enums` (library profile); no semver check in the kit | Published libraries |
| RS-10 | Bounds nobody can read; every change costs the next agent hours | None in the kit (`type_complexity` is off) | Generic libraries |
| RS-11 | `BorrowMutError` panics, `Rc` cycles that leak, atomic traffic where none was needed | None mechanical | Trees, graphs, UI state |
| RS-12 | Hidden O(n) copies in hot loops | `redundant_clone`, `implicit_clone`; Callgrind on declared hot paths | Hot paths |
| RS-13 | Callers forced to allocate; the API locks in an ownership choice | `ptr_arg`, `needless_pass_by_value` | Public APIs |
| RS-14 | More nesting, more CC, higher CRAP; the next agent copies the stale form | `manual_let_else` (not yet in tops-strict); CRAP | Everywhere |
| RS-15 | Stale copies written back over newer state | None | Stateful structs |
| RS-16 | Callers cannot branch on the failure; retries on errors that will never succeed | None | Libraries |
| RS-17 | Surprising method resolution; an API surface twice its size | None | Wrapper types |
| RS-18 | Indirection every reader pays for; mocks that multiply | Rust-TOPS §5.4 rule 9, by review | Everywhere |
| RS-19 | CC climbs, CRAP fires, tests multiply to cover branches that need not exist | CRAP, `too_many_lines`, `cognitive_complexity` | Everywhere |
| RS-20 | Code the tools cannot see into; errors reported at a `derive` line | §5.4 rule 11: each macro has a compile-fail or expand test | Libraries |
| RS-21 | More lines, worse names, the same risk | The scar-guard (§2), H-44, the density audit | Code under a CRAP cap |
| RS-22 | Quadratic time on large input | `needless_collect`; Callgrind on hot paths | Data pipelines |
| RS-23 | Memory exhaustion from a single peer | H-18 `bounded_range_io`, H-14 fuzz on untrusted ingress | Network and file parsers |
| RS-24 | Memory that grows with the largest variant times the count | `large_enum_variant`, `rc_buffer`; size assertions in tests | Long-lived and numerous data |
| RS-25 | Binary size and compile time that grow with each caller type | `cargo bloat`, `cargo llvm-lines` (§12.6) | Libraries, embedded, wasm |
| RS-26 | Complexity with no measured payoff; custom structures to maintain forever | `hot_paths` in `rust-tops.yaml` against the symbols a diff touches; review | Everywhere |
| RS-27 | The allocator dominates the profile | `format_push_string` (not yet in tops-strict); DHAT, and Callgrind's +0% heap rule on bounded fixtures (§12.4) | Declared hot paths |
| RS-28 | One slow call stalls every task on its worker; tail latency climbs | None | Async services |
| RS-29 | Throughput collapses as callers contend | None | Shared state under load |

## 3. Cure

The pillars in precedence order. A cure is complete only with its evidence: the test, lint or measurement named beside it.

### 3.1 Refined

**RS-03 primitive soup.** Parse once at the boundary into a type that carries the proof. A distinct type per identifier makes a swap a compile error, and a `NonZeroU64` inside makes `Option<UserId>` free. Evidence: the `compile_fail,E0308` doc test below, and a size test.

*Excerpt from `rust/exemplars/src/ids.rs`:*

```rust
/// Grants `user` membership of `org`.
///
/// The argument types carry the order. Swapping them does not compile:
///
/// ```compile_fail,E0308
/// use poire_rust::ids::{grant, OrgId, UserId};
/// let user: UserId = "7".parse().unwrap();
/// let org: OrgId = "9".parse().unwrap();
/// let _ = grant(org, user);
/// ```
#[must_use]
pub fn grant(user: UserId, org: OrgId) -> Membership {
    Membership { user, org }
}
```

The same pillar covers state. Use a typestate when calling a method in the wrong state is a security or data-loss bug, as reading an unverified webhook body is. For a flag with two states and no dangerous transition, an enum is enough. Anything more is RS-10.

**RS-07 timing-leaky compare.** Compare secrets in constant time. `verify_slice` does, whatever the tag's length. This replaces the sketch's `==` (flags R4, R5). The key is loaded once, refuses an empty secret, and wipes it on drop. Evidence: tests for the right tag, a changed body, a truncated tag, an empty key, `ZeroizeOnDrop` on the stored secret, and a `Debug` that prints `WebhookKey(..)`. A `compile_fail,E0599` doc test proves an unverified payload has no `body()`.

*Excerpt from `rust/exemplars/src/webhook.rs`:*

```rust
    /// Checks the HMAC-SHA256 tag over the body.
    ///
    /// The comparison runs in constant time (`verify_slice`), so the time it
    /// takes says nothing about how many leading bytes of `tag` were right.
    ///
    /// # Errors
    /// [`BadSignature`] when the tag does not match, whatever its length.
    pub fn verify(self, key: &WebhookKey, tag: &[u8]) -> Result<Payload<Verified>, BadSignature> {
        let mut mac = key.mac()?;
        mac.update(&self.body);
        mac.verify_slice(tag).map_err(|_| BadSignature)?;
        Ok(Payload {
            body: self.body,
            state: PhantomData,
        })
    }
```

`key.mac()` re-keys the MAC for each call. Building it from a secret that `new` already accepted cannot fail; if it ever did, the payload is refused. A failure there fails closed.

**RS-05 cancellation-unsafe read and RS-23 unbounded ingress.** Keep partial bytes in a struct that outlives the future, so that dropping the future loses nothing. Check the length prefix the moment its four bytes arrive, before buffering the body.

*Excerpt from `rust/exemplars/src/frames.rs`:*

```rust
    pub async fn read_frame<R>(&mut self, src: &mut R) -> Result<Option<Vec<u8>>, FrameError>
    where
        R: AsyncRead + Unpin,
    {
        loop {
            if let Some(frame) = self.take_frame()? {
                return Ok(Some(frame));
            }
            // `read_buf` is cancellation-safe: it either appends what it read or
            // nothing, and `self.buf` outlives this future.
            if src.read_buf(&mut self.buf).await? == 0 {
                return if self.buf.is_empty() {
                    Ok(None)
                } else {
                    Err(FrameError::Truncated)
                };
            }
        }
    }

    fn take_frame(&mut self) -> Result<Option<Vec<u8>>, FrameError> {
        let Some((head, rest)) = self.buf.split_first_chunk::<4>() else {
            return Ok(None);
        };
        let announced = u32::from_be_bytes(*head);
        if announced > MAX_FRAME {
            return Err(FrameError::TooLong(announced));
        }
        let Ok(len) = usize::try_from(announced) else {
            return Err(FrameError::TooLong(announced));
        };
        let Some(body) = rest.get(..len) else {
            return Ok(None);
        };
        let body = body.to_vec();
        self.buf.drain(..4 + len);
        Ok(Some(body))
    }
```

The evidence comes in two parts, a cure and a demonstrated harm. The cure: a property cuts a frame at every possible byte, cancels a read mid-frame, finishes the stream, and requires the frame back whole.

*Excerpt from the tests in `rust/exemplars/src/frames.rs`:*

```rust
    proptest::proptest! {
        #[test]
        fn property_a_frame_survives_any_cut(
            body in proptest::collection::vec(proptest::num::u8::ANY, 0..256),
            cut in 0_usize..300,
        ) {
            let runtime = tokio::runtime::Builder::new_current_thread().build().unwrap();
            let got = runtime.block_on(async {
                let whole = frame(&body);
                let (first, second) = whole.split_at(cut.min(whole.len()));
                let (mut tx, mut rx) = tokio::io::duplex(1024);
                tx.write_all(first).await.unwrap();
                let mut reader = FrameReader::new();
                // Poll once on the bytes so far; if that cannot finish, cancel it.
                let early = tokio::select! {
                    biased;
                    got = reader.read_frame(&mut rx) => Some(got.unwrap()),
                    () = std::future::ready(()) => None,
                };
                tx.write_all(second).await.unwrap();
                drop(tx);
                match early {
                    Some(frame) => frame,
                    None => reader.read_frame(&mut rx).await.unwrap(),
                }
            });
            proptest::prop_assert_eq!(got, Some(body));
        }
    }
```

The harm: the naive shape keeps its partial bytes in the future. Test `the_naive_reader_loses_bytes_on_cancel` cancels it mid-frame and shows the next read taking two body bytes as a length. No lint sees RS-05, so the test is the only detector.

*Excerpt from the tests in `rust/exemplars/src/frames.rs`:*

```rust
    async fn naive_read(src: &mut tokio::io::DuplexStream) -> io::Result<Vec<u8>> {
        let mut head = [0u8; 4];
        src.read_exact(&mut head).await?;
        let mut body = vec![0u8; usize::try_from(u32::from_be_bytes(head)).unwrap()];
        src.read_exact(&mut body).await?;
        Ok(body)
    }
```

**RS-04 guard across `.await`.** Take the lock in a short statement that ends before the `.await`. With a synchronous map, `std::sync::Mutex` is the right lock; the cure is scope, not a different mutex. Evidence: a test that requires the future to be `Send`, compiled on every run.

*Excerpt from `rust/exemplars/src/cache.rs`:*

```rust
    pub async fn get_or_fetch<F, Fut>(&self, key: &str, fetch: F) -> u64
    where
        F: FnOnce() -> Fut,
        Fut: Future<Output = u64>,
    {
        if let Some(hit) = self.lock().get(key).copied() {
            return hit;
        }
        let value = fetch().await;
        self.lock().insert(key.to_owned(), value);
        value
    }
```

The counter-example is held to its lint.

*Excerpt from `rust/exemplars/src/counter.rs`:*

```rust
/// RS-04: the guard lives across `.await`, so the future is not `Send` and
/// every other caller waits on the fetch.
#[expect(
    clippy::await_holding_lock,
    reason = "counter-example RS-04; the build fails if this lint stops firing"
)]
pub async fn held_across_await(
    map: &Mutex<HashMap<String, u64>>,
    key: &str,
    fetch: impl Future<Output = u64>,
) -> Option<u64> {
    let mut guard = map.lock().ok()?;
    let value = fetch.await;
    guard.insert(key.to_owned(), value);
    Some(value)
}
```

The cache recovers from a poisoned lock by dropping its contents and clearing the flag, with the reason in a comment. That is the reset-with-a-reason that the `rust-tops-style` rule CONC-4 permits. A test poisons the lock from a panicking thread and checks both effects.

**RS-06 detached task.** Every task has an owner that can wait for it. A `JoinSet` aborts unstarted tasks when dropped, and `shutdown` waits for the rest. The doc states the limit: a blocking task that has started runs to completion. Evidence: a test that starts two tasks and gets two results.

*Excerpt from `rust/exemplars/src/tasks.rs`:*

```rust
#[derive(Debug, Default)]
pub struct TaskPool {
    tasks: JoinSet<u64>,
}

impl TaskPool {
    /// Checksums `data` on the blocking pool, off the async worker threads.
    pub fn checksum_in_background(&mut self, data: Vec<u8>) {
        self.tasks.spawn_blocking(move || checksum(&data));
    }

    /// Waits for every task and returns the results in completion order.
    ///
    /// # Errors
    /// The first [`JoinError`]: a task panicked or was cancelled.
    pub async fn shutdown(mut self) -> Result<Vec<u64>, JoinError> {
        let mut done = Vec::with_capacity(self.tasks.len());
        while let Some(result) = self.tasks.join_next().await {
            done.push(result?);
        }
        Ok(done)
    }
}
```

**RS-02 panic on input.** Return the error. The crate's library profile denies `expect_used` and warns on `unwrap_used`, `indexing_slicing` and `panic`. Each counter-example names the lint that sees it (`port_or_panic` carries `unwrap_used` and `missing_panics_doc`).

**RS-09 unsealed API.** Every public error enum in the crate is `#[non_exhaustive]`, because the library profile's `exhaustive_enums` lint requires it. Getters and constructors carry `#[must_use]`.

**RS-01, RS-08, RS-10 without exemplars in 0.2.** The kit's workspace forbids `unsafe_code`, so an `unsafe` kernel needs a crate of its own; the cure stands as Rust-TOPS A8 and §11 state it: quarantine, a `// SAFETY:` paragraph per block, Miri, and Kani on bounded kernels. RS-08's cure is the class CI matrix and H-05, H-45 and H-48. RS-10's cure is the precedence rule itself: a type-level device earns its place by removing a real failure, as the webhook typestate does, and no further.

### 3.2 Idiomatic

**RS-11 object-graph transplant.** Store nodes in one vector and link them by small handles. A `NonZeroU32` handle makes `Option<NodeId>` four bytes, and a node with three links and a weight sixteen. The sketch's arena was twenty-eight (flag R1). The handle contract is stated, not implied (flag R3): out-of-range handles are refused; a handle from another tree that happens to be in range is not detected, and a generational arena is named for when that matters. Evidence: size assertions, link tests, and a test that refuses a stray parent.

*Excerpt from `rust/exemplars/src/arena.rs`:*

```rust
/// A handle to a node, valid only for the [`Tree`] that issued it.
///
/// Handles are plain indices. A handle from another tree that happens to be in
/// range is not detected; use a generational arena when handles can cross trees
/// or outlive removals.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct NodeId(NonZeroU32);
```

The sketch called the arena's weight sum "SIMD-ready" (flag R2). The cure says what is true instead:

*Excerpt from `rust/exemplars/src/arena.rs`:*

```rust
    /// The sum of every node's weight, as one sequential scan.
    ///
    /// The scan is cache-friendly. It is not vectorized: floating-point addition
    /// is not associative, so the compiler keeps the order as written.
    #[must_use]
    pub fn total_weight(&self) -> f32 {
        self.nodes.iter().map(|n| n.weight).sum()
    }
```

**RS-12 defensive clone and RS-13 owned-parameter habit.** Borrow the widest view the function needs: `&str` over `&String`, `&[T]` over `&Vec<T>`, and own only what is stored. Evidence: `count_long_words` takes `&str`; three counter-examples hold `redundant_clone`, `ptr_arg` and `needless_pass_by_value` to their lints.

*Excerpt from `rust/exemplars/src/counter.rs`:*

```rust
/// RS-12: a clone of a value that is never used again.
#[expect(
    clippy::redundant_clone,
    reason = "counter-example RS-12; the build fails if this lint stops firing"
)]
#[must_use]
pub fn label_len(id: u64) -> usize {
    let text = id.to_string();
    let copy = text.clone();
    copy.len()
}
```

The lint sees a clone of a value never used again. It does not see a clone made to escape a borrow error inside a loop, which is the more common fever. That one belongs to Bezel's diff trigger (§4).

**RS-14 stale floor.** Write to the declared floor. `let ... else` handles a refutable pattern at the top of a scope, and `parse_setting` uses it. Let chains (edition 2024, Rust 1.88) join several refutable patterns in one `if`. A combinator is often shorter still, so reach for a let chain only when the patterns bind values the body needs. Under edition 2024, a return-position `impl Trait` captures its lifetimes without `+ '_`, as `Tree::children` shows. Evidence: the `manual_let_else` counter-example, `first_word`.

**RS-16 stringly errors.** Each module's errors are an enum with `Display`, `std::error::Error`, `source()` where there is a cause, and `#[non_exhaustive]`. Mutation testing now holds every `Display` text to a test. This replaces the sketch's `&'static str` error (flag R5).

**RS-15 and RS-17 without exemplars in 0.2.** RS-15's cure: borrow only the fields the helper needs, through a free function or a smaller sub-struct, or split a slice or map with `split_at_mut` and `get_disjoint_mut` (Rust 1.86). RS-17's cure: implement `Deref` only on smart pointers; give wrappers the methods they mean to expose.

### 3.3 Elegant

**RS-19 arrow code.** Say the job once. `count_long_words` is one iterator chain; `squeeze_spaces` returns early on clean input and builds the rest in one pass. The counter-example `sum` holds `needless_range_loop` and `indexing_slicing` to their lints; its cure is `values.iter().sum()`.

**RS-18 ceremony, RS-20 macro first, RS-21 scar.** No exemplar can show an absence. The crate holds no trait, builder or macro, and every function sits at CRAP 6 or under without a split made for the metric. The cures are Rust-TOPS §5.4 rules 9 to 11 and the scar-guard of §2.

### 3.4 Optimal

**RS-24 wasteful layout.** Box the rare large variant; freeze data that will not grow; prefer `Arc<str>` when a shared string should cost one allocation and one hop. State each saving for what it is. The sketch grouped `Arc<str>` with `Box<[T]>` as "two words, saving 33%" (flag R11). `Box<[T]>` does save a word over `Vec<T>`. `Arc<str>` saves an allocation and a hop, and its handle is twice the size of `Arc<String>`'s. Evidence: `the_sizes_are_what_the_docs_say` asserts each number; counter-examples hold `large_enum_variant` and `rc_buffer` to their lints.

*Excerpt from `rust/exemplars/src/layout.rs`:*

```rust
/// A protocol event. The rare large variant is boxed, so every event is two words.
#[derive(Debug, Clone, PartialEq, Eq)]
#[non_exhaustive]
pub enum Event {
    /// A heartbeat.
    Ping,
    /// A counter update.
    Count(u64),
    /// A rare diagnostic dump.
    Dump(Box<[u8; 1024]>),
}
```

**RS-25 monomorphization bloat.** Keep the generic shell to one line and the body non-generic. The sketch called this "polymorphization" and added `#[inline]` (flag R8); both are gone. Evidence: one test reads through two caller types and gets the same bytes. The size claim itself needs `cargo llvm-lines` on a crate with real callers, and is written here as the reason for the shape, not as a measured result.

*Excerpt from `rust/exemplars/src/manifest.rs`:*

```rust
/// Reads a manifest file into a frozen byte buffer.
///
/// Callers pass `&str`, `String`, `&Path` or `PathBuf`. Only the one-line shell
/// is generic, so each caller type adds a call, not a second copy of the body.
///
/// # Errors
/// Any error from reading the file.
pub fn load_manifest(path: impl AsRef<Path>) -> io::Result<Box<[u8]>> {
    fn load(path: &Path) -> io::Result<Box<[u8]>> {
        Ok(std::fs::read(path)?.into_boxed_slice())
    }
    load(path.as_ref())
}
```

**RS-22 quadratic accumulation.** Count with `count()`, not by collecting. The counter-example `count_even` holds `needless_collect` to its lint.

**RS-23** is cured in §3.1, with RS-05.

**RS-26 speculative performance.** The warrant rule (POIRE-TOPS §3): an O or P technique beyond the cure of a deficiency needs a declared hot path in `rust-tops.yaml` and a measurement. The exemplar instance declares no hot paths, so the crate holds no arena or buffer trick that it cannot justify. The arena in §3.2 earns its place by curing RS-11, a correctness condition, not by speed.

### 3.5 Performant

**RS-27 allocation churn.** Reuse a buffer across calls: clear it, do not drop it. Return `Cow` when the input is usually fine as it is. The claim is held to a measurement the crate can make without a profiler: after warm-up, a thousand renders keep the same buffer address and capacity. A real hot path takes DHAT or Callgrind (Rust-TOPS §12.4).

*Excerpt from `rust/exemplars/src/scratch.rs`:*

```rust
    pub fn render(&mut self, row: &[u64]) -> Result<&str, fmt::Error> {
        self.buf.clear();
        for (i, n) in row.iter().enumerate() {
            if i > 0 {
                self.buf.push(',');
            }
            write!(self.buf, "{n}")?;
        }
        self.buf.push('\n');
        Ok(&self.buf)
    }
```

*Excerpt from `rust/exemplars/src/counter.rs`:*

```rust
/// RS-27: a fresh `String` allocated by `format!` for every field.
#[expect(
    clippy::format_push_string,
    reason = "counter-example RS-27; the build fails if this lint stops firing"
)]
#[must_use]
pub fn render_fresh(row: &[u64]) -> String {
    let mut out = String::new();
    for n in row {
        out.push_str(&format!("{n},"));
    }
    out
}
```

`squeeze_spaces` in `views.rs` is the `Cow` form. A table test checks when it borrows, and a property checks that squeezing twice borrows the second time.

**RS-28 executor starvation.** Move blocking and CPU-heavy work to the blocking pool, as `TaskPool::checksum_in_background` does with `spawn_blocking` (§3.1).

**RS-29 lock contention.** Hold a lock for the read or the write and nothing else, as `Cache::get_or_fetch` does (§3.1). The doc names the race it accepts: two callers that miss at once may both fetch.

## 4. Prevention and enforcement

### 4.1 The map

*Detector today* names what judges the condition now: a lint in the crate's library profile (the tops-strict library table, as in `examples/parser-codec`), a Clippy default, a law, a layer, or none. *Bezel trigger* is the diff token a writer-mode skill would key on. *Phantom* is a structural query, where one fits.

| id | Detector today | Bezel trigger | Phantom | Status |
|---|---|---|---|---|
| RS-01 | A8; `undocumented_unsafe_blocks`, `multiple_unsafe_ops_per_block`; Miri | `unsafe` added in a diff that also clears a borrow error | Callers of each `unsafe fn` | judged |
| RS-02 | `unwrap_used`, `expect_used`, `indexing_slicing`, `panic`; proven by `port_or_panic` | `.unwrap()`, `.expect(` on parsed input outside tests | none | judged |
| RS-03 | `fn_params_excessive_bools` (`max-fn-params-bools = 0`), proven by `render` | `bool` parameters; two id-like integers side by side | none | judged for flags; guidance for ids |
| RS-04 | `await_holding_lock` (Clippy `suspicious`), proven by `held_across_await` | `.lock()` inside `async fn` | none | judged |
| RS-05 | none; the property in §3.1 | `read_exact` or a multi-step read inside `select!` | none | guidance |
| RS-06 | none | `tokio::spawn(` whose result is not bound | Callers of `tokio::spawn`, for review | gap: Phantom PM |
| RS-07 | H-17 `constant_time_tag_cmp` (laws layer, off by default since ruling R3) | `==` on a value named `tag`, `mac`, `signature`, `token`, `hash` | none | judged when the laws layer runs |
| RS-08 | H-05, H-45, H-48 | `#[cfg(` added | none | judged when the laws layer runs |
| RS-09 | `exhaustive_enums` (library profile) | new `pub enum` | `diff-impact` on public items | judged for enums |
| RS-10 | none (`type_complexity` off) | `for<'`; `PhantomData` added to clear an error | none | guidance |
| RS-11 | none | `Rc<RefCell`, `Weak<`, a second `Arc<Mutex` in a module | none | guidance |
| RS-12 | `redundant_clone`, `implicit_clone`; proven by `label_len` | `.clone()` inside `for`, `loop` or a closure | none | judged for redundant clones; guidance in loops |
| RS-13 | `ptr_arg` (default), `needless_pass_by_value`; proven by `zero_bytes`, `shout_len` | `&String`, `&Vec<` in a signature | none | judged |
| RS-14 | `manual_let_else`, proven by `first_word`; not yet in tops-strict | `#[async_trait]`, `lazy_static!`, `once_cell::` | none | gap: Rust-TOPS PM |
| RS-15 | none | fields copied out of `self` before a `&mut self` call | none | guidance |
| RS-16 | none | `Result<_, String>`, `Box<dyn Error>` in library code | none | guidance |
| RS-17 | none | `impl Deref for` a type that is not a pointer | none | guidance |
| RS-18 | §5.4 rule 9, by review | a new `trait` | A trait with exactly one impl | gap: Phantom PM |
| RS-19 | CRAP, `too_many_lines`, `needless_range_loop`; proven by `sum` | nesting past three levels | none | judged |
| RS-20 | §5.4 rule 11, by review | a new `macro_rules!` | none | guidance |
| RS-21 | scar-guard, H-44 (laws layer), density audit | names ending `_part_N`, `helperN` | none | judged in part |
| RS-22 | `needless_collect`; proven by `count_even` | `.collect::<Vec` followed by `.len()` or `.iter()` | none | judged |
| RS-23 | H-18, H-14 | `read_to_end`, `unbounded_channel` | none | judged when the laws layer runs |
| RS-24 | `large_enum_variant`, `rc_buffer`; proven by `FatEvent`, `SharedName` | arrays over 256 bytes in an enum variant | none | judged, private items only for `rc_buffer` (§4.3) |
| RS-25 | `cargo bloat`, `cargo llvm-lines` (§12.6), by hand | a generic function body over 10 lines | none | guidance |
| RS-26 | `hot_paths` against the diff, by review | `SmallVec`, a custom hasher, `unsafe` or an arena added off `hot_paths` | none | guidance |
| RS-27 | `format_push_string`, proven by `render_fresh`; not yet in tops-strict; Callgrind and DHAT on hot paths | `format!` inside a loop | none | gap: Rust-TOPS PM |
| RS-28 | none | `std::fs::`, `std::thread::sleep` inside `async fn` | Call paths from an `async fn` to a blocking call | gap: Phantom PM |
| RS-29 | none | a `.lock()` held across a call that does I/O | none | guidance |

Of the 29 conditions, 14 are judged by the kit today, in whole or in part; three of those (RS-07, RS-08, RS-23) only when the laws layer runs, which `init` leaves off. The counter-examples prove 14 lints live. Two more conditions (RS-14, RS-27) have a lint proven live here that the tops-strict table does not carry yet. The rest are guidance or name an owner.

### 4.2 Bezel

Bezel delivers the triggers in §4.1 to a writer's seat. Each trigger fires on the tokens of the diff, not on the crate, and points to the condition's cure in §3. This needs the writer mode that the `rust-tops-style` writer-seat assessment of 2026-11-27 found missing: a `--base` that reads the working tree, changed lines only, tests exempt from the panic rules, and the crate's own lint table. Until those four asks land, the triggers are written here and nowhere else.

### 4.3 Routed to owners

To the Rust-TOPS PM, as a dated note, not a protocol edit:

1. `cargo-llvm-cov` leaves `examples/` out of its report by default. A crate there cannot meet coverage floors or a meaningful CRAP cap through the gate. This bears on roadmap 4.5, which plans an instance for `examples/parser-codec`.
2. `cargo tops init` writes `examples/**` into `gates.coverage.exclude_globs`, so a crate initialized under `examples/` excludes itself.
3. `laws_gate::a_failed_diff_is_failed_with_no_escape` runs past nextest's 20-second `ci` limit under coverage instrumentation on the build host, failing any workspace-wide gate there.
4. With `avoid-breaking-exported-api = true`, `rc_buffer` and other type lints skip public items, so the library profile cannot see `Arc<String>` in a public field.
5. Candidates for tops-strict: `manual_let_else` (RS-14) and `format_push_string` (RS-27). Both are proven live in `rust/exemplars/`.
6. **The exemplars moved to the hub** on 2026-11-28 (§0.2), so rust-tops#73 is no longer needed to hold them, and the kit's lockfile need not carry `tokio`, `hmac`, `sha2` and `zeroize`.
7. The build host's global `cargo-nextest` (0.9.137) and `cargo-crap` (0.5.0) are behind `rust-tops.lock` (0.9.145, 0.9.0). The evidence in §0.3 used pinned copies in an isolated root.
8. **Mutation passes having judged nothing for a crate below the root of its repository.** The layer's diff is `git diff "$base" HEAD` run at the root, so its paths carry the crate's directory (`rust/exemplars/src/ids.rs`), cargo-mutants matches none of them, prints "No mutants to filter", and the gate reports `mutation pass` with 0 caught and 0 missed. Any adopter whose crate is not at the root of its repository is gated by a mutation layer that judged nothing. Candidates: write the diff with `--relative` from the crate directory, as Web-TOPS now does; and refuse a pass when a non-empty diff touched the crate's sources but no mutant was judged, which the evidence rule of protocol 1.4.0 (`PROTOCOL.md` §8.3) already points toward.

To the Phantom PM, beside the structural-lints spec: a trait with exactly one impl (RS-18), call paths from an `async fn` to a blocking call (RS-28), and the callers of `tokio::spawn` for review (RS-06).

## 5. Appendix

### 5.1 Fixture map

| Module | Conditions |
|---|---|
| `ids.rs` | RS-03 |
| `webhook.rs` | RS-07, RS-03, RS-16 |
| `frames.rs` | RS-05, RS-23, RS-16 |
| `cache.rs` | RS-04, RS-29 |
| `tasks.rs` | RS-06, RS-28 |
| `views.rs` | RS-13, RS-14, RS-19, RS-27 |
| `arena.rs` | RS-11, RS-24 |
| `layout.rs` | RS-24 |
| `manifest.rs` | RS-25 |
| `scratch.rs` | RS-27 |
| `counter.rs` | RS-02, RS-03, RS-04, RS-12, RS-13, RS-14, RS-19, RS-22, RS-24, RS-27 |

### 5.2 Changes from 0.1.0

The sketch's Part I is kept as the seed of §1: its eight failure modes become 29 conditions, split where one mode held several causes and cures. Its two best ideas are kept: the borrow error read as feedback about ownership design, and refactor triggers in place of prose rules. The lexical note is cut (flag R10). Its Part III lint table is replaced by the kit's own (flag R7): this document cites configuration and never restates it. Prognosis and the excess direction are new.

Each flag from the assessment:

| Flag | Resolution |
|---|---|
| R1 | `NodeId(NonZeroU32)`; sizes asserted (4 and 16) |
| R2 | "SIMD-ready" withdrawn; the doc comment says why the sum is scalar |
| R3 | Handle contract written; out-of-range parents refused and tested |
| R4 | Constant-time `verify_slice` |
| R5 | Keyed HMAC, typed errors, secret wiped on drop |
| R6 | The lock-scope cure is `get_or_fetch`, which compiles and is `Send` |
| R7 | The kit's library profile, cited |
| R8 | Named the non-generic inner function; `#[inline]` dropped |
| R9 | Actors are not prescribed; the lock-scope cure states when a plain `std::sync::Mutex` is right |
| R10 | Cut |
| R11 | Each layout saving stated separately and asserted |

### 5.3 For 0.3

1. An `unsafe` kernel exemplar for RS-01, in a crate outside the kit's `unsafe_code = "forbid"`, with Miri and a Kani proof.
2. A feature-gated exemplar for RS-08, and an exemplar for RS-15.
3. The Bezel triggers in code, once writer mode lands.
4. The condition records in machine form (POIRE-TOPS §11).
5. Done 2026-11-27: this document lives at `rust/RUST-POIRE.md` in [Hedronite/poire-tops](https://github.com/Hedronite/poire-tops), the hub.

Draft 0.2.0, filed 2026-11-27 by Claude Code for the owner's acceptance; the exemplars moved into this repository, at `rust/exemplars/`, on 2026-11-28. Read §0.4 first: the gate's own catches show what this method is for.
