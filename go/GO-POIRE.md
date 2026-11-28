---
title: "Go-POIRE"
subtitle: "Diagnosis, prognosis and cure for Go that agents write"
type: foundry-doc
status: draft
version: 0.2.0
supersedes: "Go-POIRE sketch, 0.1.0 (2026-11-27)"
domain: foundry
created: "2026-11-27"
updated: "2026-11-27"
owner: "Hedronite"
author: "Claude Code"
acceptance: human
tags: [poire, poire-tops, go, go-tops]
---

# Go-POIRE 0.2

*Diagnosis, prognosis and cure for Go that agents write.*

Rust's compiler complains too much for an agent's comfort. Go's complains too little. A goroutine with no owner compiles. So does a map written from two handlers, an error wrapped with `%v`, a `*T` returned as an `error`, a slice handed out with spare capacity. Each passes the happy-path test the agent wrote, and each waits.

Call these **silent conditions**. Medicine has the same class: a condition with no symptoms until the day it does harm, found only by screening. Go's screening tools are good and cheap. The race detector, a goroutine-leak check, `synctest`, exact allocation counts and mutation testing each find a condition the compiler never mentions. Go-TOPS turns them into a gate. Go-POIRE names what they are screening for.

This document follows [POIRE-TOPS](../POIRE-TOPS.md): diagnosis, prognosis, cure, then prevention and enforcement. It rebuilds the 0.1.0 sketch. The sketch's catalog of failures was strong; its examples were not (flags G1 to G6 in [the 2026-11-27 assessment](../assessments/2026-11-27-poire-tops.md) §4.2, resolved in §5.2). Every code block below is an excerpt from a module that passes its Go-TOPS gate. A script copies each excerpt from the source files, so none of them is retyped.

## 0. Front

### 0.1 Floors

| Item | Version |
|---|---|
| Toolchain | go1.27.4, as `go-tops.lock` pins |
| Language | `go 1.27` in `go.mod` |
| Dependencies | none: the standard library only |
| Kit | Go-TOPS protocol 0.4.7; `gotops` built from `Hedronite/go-tops` `main` at `6f771d4`; golangci-lint 2.15.0 |
| Class | `library-core` (coverage floor 85%, CRAP cap 8) |

### 0.2 The exemplar module

The exemplars live in this repository at `go/exemplars/`, as the module `github.com/Hedronite/poire-tops/go/exemplars`. Go-TOPS gates them from `.github/workflows/go.yml`, which installs `gotops` from `Hedronite/go-tops` at a pinned commit and holds the report to the bar the kit's own CI set for them. The kit is the gate and owns the configuration; this repository holds the code (POIRE-TOPS §11). They were first written as `poire/go/` inside the kit (go-tops#51) and moved here on 2026-11-28.

The module has its own `go.mod`, a `tools/` module for the gate's pinned tools, and the `go-tops.yaml` that `gotops init` wrote, as an adopter's would.

Go has no `#[expect]`. Counter-examples that a linter can see therefore live in a module of their own, `lintproof/testdata/counter/`, and every violating line ends in a `// want` marker that names its linter. The test in package `lintproof` runs golangci-lint over that module and diffs the findings against the markers. A marker with no finding fails. So does a finding with no marker. This is the method Go-TOPS uses to prove its own law fixtures (GO_TOPS.md §8.1), applied to the detectors this document names.

**Conventions.** A fenced code block is an excerpt from the module, its file named above it. Inline code is vocabulary.

### 0.3 Evidence of record

Run on an aarch64 macOS build host, 2026-11-27, on a standalone copy of the module (then `poire/go/` in the kit) with an empty base commit, so that mutation judges every line:

```text
gotops gate --max-tier 1 --base HEAD~1        enforce: hard
  hygiene    pass   tidy, verify, toolchain go1.27.4, gofmt, golangci-lint 0 findings,
                    govulncheck (database 2026-11-24), depguard, licenses
  tests      pass   9 packages, 35 tests, -race, -shuffle
  coverage   pass   99.3% of statements (floor 85)
  crap       pass   no function over the cap of 8
  mutation   pass   39 mutants, 39 killed, 0 survived
  laws       fail   0 of 43 judged in this release; 16 required, 16 not evaluated (no_reader)
exit 1: the laws layer only
```

The laws layer fails every `hard` run today, the kit's own included: until M5 lands its readers, each required law is `not-evaluated`, and a required law that is not evaluated fails (GO_TOPS.md §3.3). The kit therefore gates itself `advisory` and has its CI assert that every other layer passes and that each required law is `not-evaluated` for `no_reader`. The exemplar instance does the same, and its `go-tops.yaml` says why in a comment. Every layer that has a reader passes under `hard`.

Rerun on an aarch64 macOS build host, 2026-11-28, from `go/exemplars/` in a copy of this repository against the commit before the module was added, as the workflow runs it, under the module's configured `advisory`: hygiene, tests, coverage and CRAP pass, and mutation judged the same 39 mutants and killed all 39. The first attempt failed mutation with `fork/exec .../mut-10.test: no such file or directory`; the rerun, with nothing changed, passed (§4.3).

Also run: `go fix -diff ./...` reports nothing to modernize in the exemplars, and rewrites the one counter-example built to be stale (§3.2, GO-16).

### 0.4 What the gate caught while this was written

1. **The leak check could not fail.** `pprof.Lookup("goroutineleak").Count()` returned 0 with a goroutine stranded, on go1.27.3. The detector runs when the profile is written: after `WriteTo`, `Count()` returned 1. A `TestMain` written from the text of law G-42, which asks for `Count()` after `m.Run`, passes whatever leaked. The exemplars write the profile first (§3.1); the law text goes to the Go-TOPS PM (§4.3).
2. **A discarded error in production code.** `Lines` first called a method returning `([]byte, error)` and dropped the error with `_`, because it is always nil. The kit's errcheck settings (G-12, `check-blank`) refuse that. The cure was a method that cannot fail, `AppendLine`, with `AppendText` as the interface wrapper.
3. **Five style findings in the tests.** Four errors discarded with `_` and one value assigned and never read.
4. **Two surviving mutants.** No test debited an account to exactly zero, so `>` could become `>=`. No test pinned the client's five-second timeout, so `5 * time.Second` could become `5 + time.Second`. Both now have tests.

## 1. Diagnosis

31 conditions, grouped by pillar in precedence order (POIRE-TOPS §3). *Cause* names why an agent in particular produces each one.

### 1.1 Refined

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GO-01 | Orphan goroutine | deficiency | PX-02 | `go func()` with no owner that waits and no way to stop it | A goroutine costs one keyword |
| GO-02 | Stranded sender | deficiency | PX-02 | An unbuffered result channel beside a `ctx.Done()` select | The early return looks like the whole story |
| GO-03 | Severed context | deficiency | none | `context.Background()` mid-stack; a request context handed to work that outlives the request; outbound calls with no context | `ctx` reads as plumbing, not as a lifetime |
| GO-04 | Unsynchronized shared state | deficiency | none | A plain map read and written by concurrent handlers | Nothing in the type says a value is shared |
| GO-05 | Copied lock | deficiency | none | A value receiver on a type holding a `sync.Mutex` or `WaitGroup` | Value receivers look simpler |
| GO-06 | Typed-nil error | deficiency | none | A `*T` variable returned as `error` while still nil | Languages with one null train the habit |
| GO-07 | Erased error chain | deficiency | none | `fmt.Errorf("...: %v", err)`; matching on `err.Error()` | `%v` prints the same text as `%w` |
| GO-08 | Ignored error | deficiency | none | `_ =` on an error; `defer f.Close()` on a file that was written | The blank identifier compiles |
| GO-09 | Unbounded input | deficiency | PX-08 | `io.ReadAll` on a body or a file from outside | The test input is always small |
| GO-10 | Path escape | deficiency | none | `filepath.Join(base, userPath)` and a prefix check | The prefix check looks like a check |
| GO-11 | Leaked resource | deficiency | none | A response body never closed; `http.DefaultClient` with no timeout; `http.Get` | The happy path ends before the leak shows |
| GO-12 | Sleep-synchronized test | deficiency | none | `time.Sleep` in a test to wait for a goroutine | Sleeping is the obvious way to wait |
| GO-13 | Type theatre | excess | PX-10 | Type parameters where one concrete type serves; constraint stacks; generic methods for their own sake | Go 1.27's generic methods are new and tempting |

### 1.2 Idiomatic

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GO-14 | Producer-side interface | deficiency | PX-03 | `FooService` interface beside `fooServiceImpl`; constructors that return the interface | Java and C# corpora |
| GO-15 | Constructor ceremony | deficiency | PX-03 | `NewX()` for a type whose zero value could work; an embedded, exported mutex | Every class needs a constructor elsewhere |
| GO-16 | Stale floor | deficiency | PX-04 | `v := v` in loops; `wg.Add(1)` and `defer wg.Done()` by hand; `for i := 0; i < b.N; i++`; `interface{}`; hand-written `min` and `max` | Pre-1.22 training data |
| GO-17 | Shadowed variable | deficiency | none | `x, err := ...` in an inner scope where `=` was meant | `:=` is one character from `=` |
| GO-18 | Log-and-return | deficiency | none | An error logged at every layer it passes through | Logging feels like handling |

### 1.3 Elegant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GO-19 | Arrow code | deficiency | none | `if` inside `if` inside `if`; `else` after a `return` | Each repair adds a branch |
| GO-20 | Grab-bag package | deficiency | PX-05 | `util`, `common`, `helpers`, `types` | A name is needed before the role is known |
| GO-21 | Reflection magic | deficiency | none | Reflection-driven DI or mapping where a function would do | Framework habits |
| GO-22 | Scar | excess | PX-06 | Functions split only to pass a CRAP cap | A metric obeyed instead of the domain |

### 1.4 Optimal

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GO-23 | Unbounded fan-out | deficiency | PX-08 | `go process(item)` in a loop over input of any size | Goroutines look free |
| GO-24 | Slice aliasing | deficiency | none | An internal slice returned with spare capacity; two `append`s from one base | Slices look like values |
| GO-25 | Pinned buffer | deficiency | none | A small sub-slice of a large read buffer kept in a cache | The sub-slice looks small |
| GO-26 | Padded layout | deficiency | none | Fields in arrival order on a type held by the million | Field order costs nothing to write |
| GO-27 | Quadratic accumulation | deficiency | PX-07 | `s += line` in a loop | String concatenation reads as appending |
| GO-28 | Speculative performance | excess | PX-09 | `sync.Pool`, `unsafe` string tricks, hand-rolled escape avoidance off any declared hot path | The sketch's P and O sections, read as defaults |

### 1.5 Performant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| GO-29 | Heap escape on a hot path | deficiency | none | Pointers to small values returned per call; a stack buffer returned and so moved to the heap | Escape analysis is invisible in the source |
| GO-30 | Boxing in a hot loop | deficiency | none | `fmt.Sprintf` per field per event; values passed through `any` in a loop | `fmt` is the first tool to hand |
| GO-31 | Lock held across I/O | deficiency | none | A mutex held while writing to disk or the network | The lock is taken where the data is |

## 2. Prognosis

| id | If left | Forecast by | Matters most in |
|---|---|---|---|
| GO-01 | Goroutines that pile up under load until memory runs out | The leak check in `TestMain` (G-42); `synctest`'s refusal to end a bubble with goroutines still running | Services |
| GO-02 | One parked goroutine per timed-out request, forever | The leak check (G-42), with the profile written first (§0.4) | Request handlers |
| GO-03 | Deadlines and traces lost mid-stack; audit writes aborted when the response flushes | G-16, G-17 (laws, M5) | Services |
| GO-04 | `fatal error: concurrent map writes`, which `recover` cannot catch | The race detector, which every test run enables | Shared caches |
| GO-05 | Callers locking separate copies; no mutual exclusion at all | `govet` copylocks (style pass today; G-07 at M5) | Types with a lock |
| GO-06 | A success reported as a failure, then a nil dereference | None | Error-returning APIs |
| GO-07 | `errors.Is` and `errors.As` silently false; retries on the wrong class of failure | errorlint (G-11, M5) | Libraries |
| GO-08 | A failed flush or close reported as success; data lost | errcheck with `check-blank` (style pass today; G-12) | Anything that writes |
| GO-09 | Memory exhaustion from one large body | G-20 (heuristic, not yet judged) | Services and parsers |
| GO-10 | Reads outside the intended directory, including through a symlink swapped in after a check | None in the kit | File servers, archive tools |
| GO-11 | Connection pools drained; requests that hang without a timeout | bodyclose, noctx (G-18, G-16, M5); G-19 | HTTP clients |
| GO-12 | Tests that pass on a fast laptop and fail in CI | G-08 (analyzer, M5) | Concurrency tests |
| GO-13 | Signatures nobody can read | None | Libraries |
| GO-14 | Every new method breaks every mock; callers lose the concrete type's methods | None in the kit; ireturn proven here | Package boundaries |
| GO-15 | Callers forced through a constructor for no gain; locks exposed on the public API | None | Library types |
| GO-16 | The next agent copies the stale form, and the codebase drifts further from the floor | G-33 (floor); `go fix -diff` (§0.3); copyloopvar | Everywhere |
| GO-17 | The outer variable keeps a stale value, often a nil error | govet shadow (not in the kit) | Long functions |
| GO-18 | One failure, four log entries, and no clear owner of the error | None | Services |
| GO-19 | CC climbs and CRAP fires | CRAP (cap 8); nestif proven here | Everywhere |
| GO-20 | A package everything imports; cycles waiting to form | None in the kit; Phantom candidate | Repositories over time |
| GO-21 | Control flow nobody can trace | None | Services |
| GO-22 | More functions, the same risk | The scar-guard policy | Code under a CRAP cap |
| GO-23 | Exhausted file descriptors and connection pools under a large input | None | Batch work |
| GO-24 | One caller's append overwrites another caller's data | None; a test shows it (§3.4) | Types that hand out slices |
| GO-25 | A 16-byte key holding a megabyte buffer alive | None | Caches |
| GO-26 | Memory and GC scan time grow with padding | govet fieldalignment (not in the kit) | Types held by the million |
| GO-27 | Allocation and copy cost that grows with the square of the input | Exact allocation counts (§3.4); the allocs layer (M6) | Report and log builders |
| GO-28 | Complexity with no measured payoff | Review against declared hot paths | Everywhere |
| GO-29 | GC pressure and latency on the hot path | `-gcflags=-m`; exact allocation counts; the allocs layer (M6) | Hot paths |
| GO-30 | Allocation per field per event | perfsprint (not in the kit); allocation counts | Logging, metrics |
| GO-31 | Every writer waits on one slow disk or socket | G-06 (heuristic, not yet judged) | Shared state |

## 3. Cure

### 3.1 Refined

**GO-01 orphan goroutine and GO-02 stranded sender.** Every goroutine has an owner that waits for it and a way to be told to stop. `First` gives each result a slot in a buffered channel, cancels the losers, and waits for them before it returns. `WaitGroup.Go` (Go 1.25) replaces the `Add` and `Done` pair, which agents misplace. The doc comment states what the function cannot fix: a probe that ignores its context delays the return. This replaces the sketch's version, whose deferred `Wait` could hold the winner's return behind the slowest probe (flag G5).

*Excerpt from `go/exemplars/fanout/fanout.go`:*

```go
func First[T any](ctx context.Context, endpoints []string, probe func(context.Context, string) (T, error)) (T, error) {
	var zero T
	if len(endpoints) == 0 {
		return zero, ErrNoEndpoints
	}
	ctx, cancel := context.WithCancel(ctx)
	var wg sync.WaitGroup
	defer func() {
		cancel()
		wg.Wait()
	}()

	type outcome struct {
		val T
		err error
	}
	results := make(chan outcome, len(endpoints))
	for _, ep := range endpoints {
		wg.Go(func() {
			val, err := probe(ctx, ep)
			results <- outcome{val: val, err: err}
		})
	}

	errs := make([]error, 0, len(endpoints))
	for range endpoints {
		select {
		case <-ctx.Done():
			return zero, ctx.Err()
		case r := <-results:
			if r.err == nil {
				return r.val, nil
			}
			errs = append(errs, r.err)
		}
	}
	return zero, errors.Join(errs...)
}
```}

The evidence runs in a `synctest` bubble, where time is virtual and exact: the first success returns at precisely 10 ms of bubble time, and both slow probes see cancellation. Every package that starts goroutines checks for leaks after its tests. The check writes the profile before it reads the count. Read alone, the count reports zero (§0.4).

*Excerpt from `go/exemplars/audit/audit_test.go`, the body of `TestMain`:*

```go
	code := m.Run()
	// Writing the profile is what runs the leak detector; Count alone reads
	// the last run, which before a write is zero (go1.27.3).
	leaks := pprof.Lookup("goroutineleak")
	var stacks strings.Builder
	if err := leaks.WriteTo(&stacks, 1); err != nil {
		fmt.Fprintln(os.Stderr, "leak check:", err)
		os.Exit(1)
	}
	if leaks.Count() > 0 {
		fmt.Fprintf(os.Stderr, "goroutine leak: %d goroutine(s) blocked forever\n%s", leaks.Count(), stacks.String())
		os.Exit(1)
	}
	os.Exit(code)
```

The check is proven live. GO-02's counter-example strands a sender behind an unbuffered channel. A test runs the package's test binary again as a child with that counter-example switched on, and requires the child to fail its leak check and name `strandedFirst` in the stack.

*Excerpt from `go/exemplars/fanout/fanout_test.go`:*

```go
func strandedFirst(ctx context.Context, probe func() int) (int, error) {
	ch := make(chan int)
	go func() { ch <- probe() }()
	select {
	case v := <-ch:
		return v, nil
	case <-ctx.Done():
		return 0, ctx.Err()
	}
}
```}

**GO-03 severed context.** A context is a lifetime. Work that must outlive the request keeps the request's values and drops its cancellation with `context.WithoutCancel`, then takes a bound of its own. The owner of that work waits for it on shutdown. A test cancels the request before the write runs and gets the write, with its trace id; another hangs the sink and gets `DeadlineExceeded` at exactly the bound.

*Excerpt from `go/exemplars/audit/audit.go`:*

```go
func (r *Recorder) Record(ctx context.Context, e Event) {
	detached := context.WithoutCancel(ctx)
	r.wg.Go(func() {
		wctx, cancel := context.WithTimeout(detached, r.timeout)
		defer cancel()
		if err := r.sink(wctx, e); err != nil {
			r.mu.Lock()
			r.errs = append(r.errs, fmt.Errorf("audit %s %s: %w", e.Actor, e.Action, err))
			r.mu.Unlock()
		}
	})
}
```}

**GO-04 unsynchronized state and GO-15 constructor ceremony.** Put the mutex beside the data it guards, as an unexported named field, never embedded. Make the zero value work, so no constructor is needed. A test runs a hundred concurrent credits under the race detector and gets a hundred.

*Excerpt from `go/exemplars/ledger/ledger.go`:*

```go
// Ledger holds balances. Its zero value is an empty ledger, ready to use, and
// safe for concurrent use. A Ledger must not be copied after first use.
type Ledger struct {
	mu       sync.Mutex // guards balances
	balances map[string]int64
}
```}

**GO-05 copied lock.** Methods on a type that holds a lock take a pointer receiver. The counter-example takes a value receiver; govet's copylocks reports it, and the lint proof holds it there.

*Excerpt from `go/exemplars/lintproof/testdata/counter/counter.go`:*

```go
// GO-05: a value receiver copies the lock, so each call locks its own copy.
type Tally struct {
	mu sync.Mutex
	n  int
}

func (t Tally) Count() int { // want govet/copylocks
	t.mu.Lock()
	defer t.mu.Unlock()
	return t.n
}
```

**GO-06 typed-nil error.** Return a literal `nil` for success. Never return a typed pointer variable as an `error`. No linter in the kit sees this, so the harm is shown as a test.

*Excerpt from `go/exemplars/ledger/ledger_test.go`:*

```go
func TestATypedNilIsNotNil(t *testing.T) {
	typed := func() error {
		var over *OverdraftError // stays nil
		return over
	}
	if typed() == nil {
		t.Fatal("a typed nil compared equal to nil")
	}
}
```}

**GO-07 erased error chain.** Wrap with `%w`, describe the operation and not the failure ("debit b", not "failed to debit"), and let callers branch with `errors.Is` and `errors.As`. `Debit` returns a wrapped sentinel for an unknown account and a typed error for an overdraft. The counter-example `Load` wraps with `%v`, and errorlint reports it.

*Excerpt from `go/exemplars/ledger/ledger.go`:*

```go
func (l *Ledger) Debit(account string, amount int64) error {
	l.mu.Lock()
	defer l.mu.Unlock()
	balance, ok := l.balances[account]
	if !ok {
		return fmt.Errorf("debit %s: %w", account, ErrUnknownAccount)
	}
	if amount > balance {
		return &OverdraftError{Account: account, Balance: balance, Debit: amount}
	}
	l.balances[account] = balance - amount
	return nil
}
```}

**GO-08 ignored error.** A close error on a file is where a failed flush first shows. Return it. `ingest.Read` joins every close error into its result with a named return, so nothing is dropped and nothing is suppressed. The counter-example `Save` discards `f.Close()` with `_ =`; errcheck with `check-blank`, which the kit's style pass runs today, reports it.

**GO-09 unbounded input and GO-10 path escape.** Read untrusted input through a limit. Read one byte past the limit, so that an exactly full input is accepted and a larger one is refused rather than silently truncated. Open untrusted names through `os.Root` (Go 1.24), which refuses `..`, absolute paths and symbolic links that leave the directory, at the moment of the open. A prefix check leaves a window between the check and the open in which the file can be swapped. Tests refuse a `..` path, an absolute path, a symlink out, and a file one byte over the limit, and accept one exactly at it.

*Excerpt from `go/exemplars/ingest/ingest.go`:*

```go
func Read(dir, name string) (data []byte, err error) {
	root, err := os.OpenRoot(dir)
	if err != nil {
		return nil, fmt.Errorf("ingest %s: %w", dir, err)
	}
	defer func() { err = errors.Join(err, root.Close()) }()
	f, err := root.Open(name)
	if err != nil {
		return nil, fmt.Errorf("ingest %s: %w", name, err)
	}
	defer func() { err = errors.Join(err, f.Close()) }()
	data, err = io.ReadAll(io.LimitReader(f, MaxFile+1))
	if err != nil {
		return nil, fmt.Errorf("ingest %s: %w", name, err)
	}
	if len(data) > MaxFile {
		return nil, ErrTooLarge
	}
	return data, nil
}
```}

**GO-11 leaked resource.** Every request carries the caller's context and the client's own timeout, every body is closed, and the status is checked before the body is trusted. The exemplar's client never uses `http.DefaultClient`. The counter-example `Fetch` calls `http.Get` and never closes the body; bodyclose and noctx both report its one line.

*Excerpt from `go/exemplars/quote/quote.go`:*

```go
func (c *Client) Rate(ctx context.Context, from, to string) (Rate, error) {
	target := c.base + "/rate?" + url.Values{"from": {from}, "to": {to}}.Encode()
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, target, nil)
	if err != nil {
		return Rate{}, fmt.Errorf("quote %s/%s: %w", from, to, err)
	}
	resp, err := c.http.Do(req)
	if err != nil {
		return Rate{}, fmt.Errorf("quote %s/%s: %w", from, to, err)
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return Rate{}, &StatusError{Code: resp.StatusCode}
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, MaxBody+1))
	if err != nil {
		return Rate{}, fmt.Errorf("quote %s/%s: read: %w", from, to, err)
	}
	if len(body) > MaxBody {
		return Rate{}, ErrTooLarge
	}
	var r Rate
	if err := json.Unmarshal(body, &r); err != nil {
		return Rate{}, fmt.Errorf("quote %s/%s: decode: %w", from, to, err)
	}
	if r.From != from || r.To != to || r.Micro <= 0 {
		return Rate{}, fmt.Errorf("quote %s/%s: %w", from, to, ErrBadRate)
	}
	return r, nil
}
```}

**GO-12 sleep-synchronized test.** Test time and concurrency in a `synctest` bubble (Go 1.25): time is virtual, advances only when every goroutine in the bubble is blocked, and the bubble fails if a goroutine outlives it. The fan-out tests assert exact durations: four virtual seconds for ten one-second items three at a time, never "about four".

*Excerpt from `go/exemplars/fanout/fanout_test.go`:*

```go
		err := Each(t.Context(), make([]int, 10), 3, func(ctx context.Context, _ int) error { return fn(ctx, 0) })
		if err != nil {
			t.Fatalf("Each = %v, want nil", err)
		}
		if p := peak.Load(); p != 3 {
			t.Errorf("peak concurrency %d, want 3", p)
		}
		if elapsed := time.Since(start); elapsed != 4*time.Second {
			t.Errorf("10 one-second items at 3 wide took %v, want 4s", elapsed)
		}
```

**GO-13 type theatre.** No exemplar. The cure is the precedence rule: a type parameter earns its place when one body serves several element types, as `First[T]` and `Each[T]` do, and not otherwise.

### 3.2 Idiomatic

**GO-14 producer-side interface.** Accept interfaces, return structs. The interface belongs to the consumer, sized to what the consumer calls. `checkout` declares the one method it needs; `quote.New` returns `*quote.Client`, which satisfies it without naming it. The test's fake is a function type, not a framework.

*Excerpt from `go/exemplars/checkout/checkout.go`:*

```go
// Rates is what checkout needs from an exchange-rate source. [*quote.Client]
// satisfies it; a test passes a function.
type Rates interface {
	Rate(ctx context.Context, from, to string) (quote.Rate, error)
}
```}

*Excerpt from `go/exemplars/checkout/checkout_test.go`:*

```go
// rateFunc is the whole fake: no mock framework, no generated code.
type rateFunc func(ctx context.Context, from, to string) (quote.Rate, error)

func (f rateFunc) Rate(ctx context.Context, from, to string) (quote.Rate, error) {
	return f(ctx, from, to)
}
```}

The counter-example `NewStore` returns an interface declared beside its only implementation; ireturn reports it.

**GO-16 stale floor.** Write to the floor the module declares. The exemplars use `WaitGroup.Go`, `for range n`, the `max` builtin, `slices.Clip`, `maps.Clone`, `t.Context()`, `b.Loop()`, `reflect.TypeFor`, `os.Root` and `synctest`. Two detectors watch the floor. `go fix -diff ./...`, whose modernizers were rewritten in Go 1.26, reports nothing to change in the exemplars. And it rewrites the counter-example, as copyloopvar reports it:

*Excerpt from `go/exemplars/lintproof/testdata/counter/counter.go`:*

```go
func Names(users []string) []func() string {
	out := make([]func() string, 0, len(users))
	for _, u := range users {
		u := u // want copyloopvar
		out = append(out, func() string { return u })
	}
	return out
}
```}

**GO-17 shadowed variable.** Use `=` when the variable exists. The counter-example `Parse` declares an inner `err` that hides the outer one, so the function returns the wrong error; govet's shadow analyzer reports it.

**GO-18 log-and-return.** Return the error with context, or log it and stop; never both. The exemplars log nothing. Their errors carry their context up to whoever owns the decision.

### 3.3 Elegant

**GO-19 arrow code.** Keep the happy path on the left margin: handle each failure where it appears and return. Every exemplar function reads top to bottom, and every one sits under the CRAP cap of 8. The counter-example `Grade` nests four conditions; nestif reports it.

**GO-20 grab-bag package.** Name packages for what they own: `ledger`, `quote`, `checkout`, `ingest`, `packet`, `telemetry`. None is called `util`.

**GO-21 reflection magic and GO-22 scar.** No exemplar can show an absence. The module wires everything with plain function parameters, and splits no function to satisfy a metric.

### 3.4 Optimal

**GO-23 unbounded fan-out.** Bound concurrency to what the downstream can take. `Each` holds a slot per running call and stops starting work when its context ends. Its test measures the peak: exactly 3 at a limit of 3, and exactly one started item after a cancel.

*Excerpt from `go/exemplars/fanout/fanout.go`:*

```go
func Each[T any](ctx context.Context, items []T, limit int, fn func(context.Context, T) error) error {
	slots := make(chan struct{}, max(limit, 1))
	errs := make([]error, len(items))
	var wg sync.WaitGroup
	for i, item := range items {
		select {
		case <-ctx.Done():
			wg.Wait()
			return errors.Join(append(errs, ctx.Err())...)
		case slots <- struct{}{}:
		}
		wg.Go(func() {
			defer func() { <-slots }()
			errs[i] = fn(ctx, item)
		})
	}
	wg.Wait()
	return errors.Join(errs...)
}
```}

**GO-24 slice aliasing and GO-25 pinned buffer.** Hand out slices with their capacity clipped, and copy small values out of large buffers. An identifier becomes an array, a value with no backing store at all. The test shows the harm first: two callers append to the same unclipped list, and the second overwrites the first.

*Excerpt from `go/exemplars/packet/packet.go`:*

```go
func Header(frame []byte) (ID, []byte, error) {
	if len(frame) < 18 {
		return ID{}, nil, ErrShort
	}
	id := ID(frame[:16])
	n := int(binary.BigEndian.Uint16(frame[16:18]))
	if len(frame) < 18+n {
		return ID{}, nil, ErrShort
	}
	return id, bytes.Clone(frame[18 : 18+n]), nil
}
```}

*Excerpt from `go/exemplars/packet/packet_test.go`:*

```go
	unclipped := tags.list
	first := append(unclipped, "x")
	_ = append(unclipped, "y") // a second caller, writing into the same spare slot
	if first[3] != "y" {
		t.Fatalf("expected the shared slot to be overwritten, got %q", first[3])
	}

	first = append(tags.List(), "x")
	second := append(tags.List(), "y")
	if first[3] != "x" || second[3] != "y" {
		t.Fatalf("clipped lists collided: %q, %q", first[3], second[3])
	}
```

**GO-26 padded layout.** On a type held in large numbers, order fields largest first. `telemetry.Event` is 64 bytes; the same fields in the order an author might first write them take 72, and a test asserts both numbers. Do this for types that are numerous, not for every struct. Field order is also a reading order, and for a type with three instances the reading order wins (GO-28). The counter-example `Sample` pads 24 bytes into 32; fieldalignment reports it. A slice of values instead of pointers lets the collector skip a span only when the element type holds no pointers at all, and `Event` holds a `*time.Location` and a zone pointer, so it is scanned either way (flag G4).

*Excerpt from `go/exemplars/telemetry/telemetry.go`:*

```go
// Event is one timed request. Its fields are ordered largest first, so the
// struct carries no padding: 64 bytes, where the same fields in arrival order
// take 72.
type Event struct {
	At      time.Time
	Source  netip.Addr
	Latency time.Duration
	Status  uint16
	Retried bool
}
```}

**GO-27 quadratic accumulation.** Grow one buffer and convert once. Measured exactly: `Lines` over 200 events makes 2 allocations; the same work with `s +=` makes 1,399.

**GO-28 speculative performance.** The warrant rule (POIRE-TOPS §3) holds: no pool, no `unsafe`, no escape trick without a declared hot path and a measurement. The module has none.

### 3.5 Performant

**GO-29 heap escape on a hot path and GO-30 boxing.** Let the caller own the buffer. `AppendLine` appends to the slice it is given and returns it. A caller that reuses one buffer formats every event with zero allocations. This replaces the sketch's `FormatLine`, whose stack array escaped to the heap because the function returned a slice of it (flag G1).

*Excerpt from `go/exemplars/telemetry/telemetry.go`:*

```go
func (e Event) AppendLine(dst []byte) []byte {
	dst = e.At.UTC().AppendFormat(dst, time.RFC3339Nano)
	dst = append(dst, " src="...)
	dst = e.Source.AppendTo(dst)
	dst = append(dst, " status="...)
	dst = strconv.AppendUint(dst, uint64(e.Status), 10)
	dst = append(dst, " latency_ns="...)
	dst = strconv.AppendInt(dst, e.Latency.Nanoseconds(), 10)
	if e.Retried {
		dst = append(dst, " retried"...)
	}
	return append(dst, '\n')
}
```}

The measurement is exact and runs in every test run, race detector included. A benchmark with `b.Loop` and `ReportAllocs` is there for local work. Counted: 0 allocations into a reused buffer, 6 for the `fmt.Sprintf` version of the same line.

*Excerpt from `go/exemplars/telemetry/telemetry_test.go`:*

```go
	reused := testing.AllocsPerRun(100, func() {
		buf = sample.AppendLine(buf[:0])
	})
	if reused != 0 {
		t.Errorf("AppendText into a reused buffer: %v allocs, want 0", reused)
	}

	boxed := testing.AllocsPerRun(100, func() {
		_ = fmt.Sprintf("%s src=%s status=%d latency_ns=%d", sample.At.Format(time.RFC3339Nano), sample.Source, sample.Status, sample.Latency.Nanoseconds())
	})
	if boxed < 2 {
		t.Errorf("the fmt version: %v allocs, expected several", boxed)
	}
```

The counter-example `Label` formats an `int` with `fmt.Sprintf`; perfsprint reports it.

**GO-31 lock held across I/O.** Copy under the lock and write outside it. `Ledger.Snapshot` returns a copy, so a slow disk or socket never blocks a credit.

## 4. Prevention and enforcement

### 4.1 The map

*Today* names what judges the condition now. The kit's **style pass** runs golangci-lint's standard set (errcheck with `check-blank`, govet's default analyzers including copylocks, ineffassign, staticcheck, unused) and depguard. The **law pass** runs at M5; until then its laws are `not-evaluated`. *Proven here* means the lint proof in §0.2 holds the detector to a counter-example.

| id | Today | Proven here | Bezel trigger | Phantom | Status |
|---|---|---|---|---|---|
| GO-01 | the leak check, when a package has one; G-01, G-42 at M5 | the leak check, through GO-02's child test | a `go` statement with no owner in scope | callers of each function that starts goroutines | judged in the exemplars |
| GO-02 | the leak check; G-05 at M5 | the leak check | `make(chan T)` beside a `ctx.Done()` select | none | judged in the exemplars |
| GO-03 | G-16, G-17 at M5 | noctx | `context.Background()` outside `main`; a request context passed into `go` | none | at M5 |
| GO-04 | the race detector | the race detector | a map field without a mutex beside it | none | judged |
| GO-05 | govet copylocks | yes | a value receiver on a type with a lock | none | judged |
| GO-06 | none | a harm test | a `*T` variable returned as `error` | none | gap: Go-TOPS PM |
| GO-07 | errorlint at M5 (G-11) | yes | `%v` with an error argument | none | at M5 |
| GO-08 | errcheck `check-blank` | yes | `_ =` on an error; `defer f.Close()` on a written file | none | judged |
| GO-09 | G-20 heuristic, not yet judged | tests at the limit | `io.ReadAll` on a body or file | none | gap |
| GO-10 | none | tests | `filepath.Join` with a request value | none | gap: Go-TOPS PM |
| GO-11 | G-18, G-16 at M5; G-19 | bodyclose, noctx | `http.Get`, `http.DefaultClient`, a body with no `Close` | none | at M5 |
| GO-12 | G-08 at M5 | `synctest` tests | `time.Sleep` in a `_test.go` file | none | at M5 |
| GO-13 | none | none | a type parameter used with one type | none | guidance |
| GO-14 | none | ireturn | an interface declared beside its only implementation | an interface with one implementation, in the same package | gap: Go-TOPS and Phantom PMs |
| GO-15 | none | none | `New` with no arguments and no error | none | guidance |
| GO-16 | G-33; `go fix -diff` by hand | copyloopvar; `go fix -diff` | `v := v`, `wg.Add(1)`, `b.N` | none | gap: Go-TOPS PM |
| GO-17 | none | govet shadow | `:=` in an inner scope on a name from an outer one | none | gap: Go-TOPS PM |
| GO-18 | none | none | a log call followed by `return err` | none | guidance |
| GO-19 | CRAP cap 8 | nestif | nesting past three levels | none | judged by CRAP |
| GO-20 | none | none | a new package named `util`, `common`, `helpers` | high fan-in packages with no domain | gap: Phantom PM |
| GO-21 | none | none | `reflect` in non-test code | none | guidance |
| GO-22 | the scar-guard policy | none | functions named `*Part1`, `helper2` | none | guidance |
| GO-23 | none | a peak-concurrency test | `go` inside a `for` over input | none | gap: Go-TOPS PM |
| GO-24 | none | a harm test | returning a slice field | none | guidance |
| GO-25 | none | a capacity test | a sub-slice stored in a map or struct | none | guidance |
| GO-26 | none | govet fieldalignment | a new struct on a declared hot type | none | guidance |
| GO-27 | none; the allocs layer at M6 | exact allocation counts | `+=` on a string in a loop | none | at M6 |
| GO-28 | review | none | `sync.Pool`, `unsafe` off hot paths | none | guidance |
| GO-29 | none; the allocs layer at M6 | exact allocation counts | a function returning a slice of a local array | none | at M6 |
| GO-30 | none | perfsprint; allocation counts | `fmt.Sprintf` in a loop | none | gap: Go-TOPS PM |
| GO-31 | G-06 heuristic, not yet judged | none | I/O between `Lock` and `Unlock` | none | guidance |

### 4.2 Bezel

The triggers in §4.1 key on tokens in the diff, as Rust-POIRE's do. They need the same writer mode: changed lines only, tests exempt where the rule is about production code, and the module's own lint configuration.

### 4.3 Routed to owners

To the Go-TOPS PM, as a dated note:

1. **G-42 cannot fail as worded on Go 1.27.** `pprof.Lookup("goroutineleak").Count()` reports the last detection, and detection runs when the profile is written; with no write it is 0 (go1.27.3, §0.4). The law should require `WriteTo` before `Count`. Its syntactic predicate also forbids moving the check into a helper, which is why each exemplar package repeats it.
2. A `hard` run fails for every adopter until M5 lands the law readers. Known, and stated in the kit's own config; repeated here because it decides what "gated" can mean for any exemplar today.
3. Law candidates proven live in `lintproof`: ireturn (GO-14), govet shadow (GO-17), perfsprint (GO-30), nestif (GO-19), and `go fix -diff` producing no diff (GO-16). Candidates with no linter yet: typed-nil error returns (GO-06), unbounded fan-out (GO-23), and untrusted paths outside `os.Root` (GO-10).
4. **The exemplars moved to the hub** on 2026-11-28 (§0.2), so go-tops#51 is no longer needed to hold them. Its `poire-go` job is the model for the hub's workflow, whose report assertion is the job's own.
5. The lint proof needs golangci-lint on `PATH`. The gate keeps its pinned binary in `.go-tops/bin`; the job must put it on `PATH` for the test run.
6. **A mutation run failed once and passed on the rerun.** On the build host, `gotops gate` reported `run mutant ingest/ingest.go:37: fork/exec <tmp>/gotops-overlay-*/mut-10.test: no such file or directory`; the same command on the same tree then killed all 39 mutants. A flake in how the overlay runner keeps its compiled test binaries.

To the Phantom PM: interfaces with exactly one implementation in the same package (GO-14), and high fan-in packages with generic names (GO-20). Both join the Rust queries in Rust-POIRE §4.3.

## 5. Appendix

### 5.1 Fixture map

| Package | Conditions |
|---|---|
| `fanout` | GO-01, GO-02, GO-12, GO-23 |
| `audit` | GO-01, GO-03, GO-12 |
| `ledger` | GO-04, GO-06, GO-07, GO-15, GO-31 |
| `quote` | GO-03, GO-09, GO-11 |
| `checkout` | GO-14 |
| `ingest` | GO-08, GO-09, GO-10 |
| `packet` | GO-24, GO-25 |
| `telemetry` | GO-26, GO-27, GO-29, GO-30 |
| `lintproof` | GO-03, GO-05, GO-07, GO-08, GO-11, GO-14, GO-16, GO-17, GO-19, GO-26, GO-30 |

### 5.2 Changes from 0.1.0

The sketch's eight failure modes become 31 conditions. Its strongest idea is kept and made the frame: Go's permissiveness hides conditions that only runtime screening finds. Its refactor triggers become §4.1's Bezel column. Its Part III lint table is replaced by the kit's own configuration and the lint proof; this document cites configuration and never restates it. Prognosis and the excess direction are new.

| Flag | Resolution |
|---|---|
| G1 | `AppendLine` appends to a caller-owned slice; 0 allocations counted |
| G2 | The lint proof names each govet analyzer it enables; law linters stay in the kit's law pass |
| G3 | Typed-nil has no linter; GO-06 says so and shows the harm in a test |
| G4 | The noscan condition is stated with GO-26 |
| G5 | `First` cancels before it waits; its contract is in the doc comment; a test asserts the exact return time |
| G6 | Every version claim here was run on go1.27.3 or go1.27.4. The unchecked ones (a size-specialized allocator, `httptest.NewTestServer`, `go fix` analyzer names) are dropped |

### 5.3 For 0.3

1. Law verdicts in the evidence once M5 lands, and a `hard` instance.
2. Exemplars for GO-13, GO-18 and GO-21, if a form worth showing exists.
3. A `concurrency-runtime` or `binary-service` exemplar, once the kit has its profile.
4. The Bezel triggers in code, with Rust's.

Draft 0.2.0, filed 2026-11-27 by Claude Code for the owner's acceptance; the exemplars moved into this repository, at `go/exemplars/`, on 2026-11-28. Read §0.4 first.
