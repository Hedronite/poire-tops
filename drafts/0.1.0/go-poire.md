> First-draft sketch, version 0.1.0, kept as filed. It is superseded where a 0.2 exists, and its examples carry the defects listed in [the 2026-11-27 assessment](../../assessments/2026-11-27-poire-tops.md) §4.

# **Autonomous Agents and the Craft of Go: Failure Modes & The POIRE Principles**

If Rust confronts autonomous coding agents with an unforgiving compiler that triggers greedy local symptom-patching, Go presents the exact opposite trap: **deceptive permissiveness**. Designed around a deliberately compact grammar, sub-second compilation, structural typing, and concurrent garbage collection, Go allows language models to generate syntactically valid code that compiles on the first try and passes happy-path unit tests with ease. Yet beneath that frictionless surface, Go pushes critical invariants—goroutine lifecycle ownership, channel readiness, shared-memory synchronization, interface fat-pointer representation, slice backing-array aliasing, and heap-escape behavior—entirely into runtime discipline and idiomatic convention.

When an agent treats go build success as proof of correctness, it produces services riddled with silent goroutine leaks, fatal concurrent map panics, typed-nil error traps, heap-allocation churn, and transplanted Java/TypeScript object hierarchies. Pairing an autopsy of these failure modes with a constructive engineering standard, Part II adapts the **POIRE** framework—the exact five-letter English dictionary anagram of E-P-I-O-R (**P**erformant, **O**ptimal, **I**diomatic, **R**efined, **E**legant)—to modern Go through version 1.27.

## **Part I: Enumerating & Elucidating Coding Agents' Struggles with Go**

### **1\. Goroutine Leaks, Unbounded Fan-Out, and Context Abandonment**

Because spawning a goroutine costs only a go keyword and a few kilobytes of initial stack space, agents treat concurrency as free and routinely violate structured lifecycle ownership:

* **The Unbuffered-Channel Early-Return Leak:** Agents frequently spawn a helper goroutine that writes a single result into an unbuffered channel (ch := make(chan Result)) while the parent selects between that channel and ctx.Done(). When the context times out first, the parent returns immediately; with no receiver left and zero buffer capacity in ch, the child goroutine parks permanently in memory after its downstream call finishes.  
* **Unbounded Goroutine Storms:** Faced with a slice of 50,000 items, agents often spawn go process(item) directly inside a for loop without a worker pool or errgroup.SetLimit semaphore—overwhelming downstream file descriptors, database connection pools, and the Go scheduler.  
* **Broken** context.Context **Lifecycles:** Agents break cancellation trees in both directions: calling context.Background() mid-stack inside a request handler (severing deadlines and distributed trace propagation), or passing an HTTP handler's r.Context() into an asynchronous audit task that immediately aborts the instant the HTTP response flushes, instead of detaching cancellation cleanly via context.WithoutCancel paired with an explicit context.WithTimeout.

### **2\. Shared-Memory Data Races &** sync **Primitive Misuse**

Without a compile-time borrow checker or Send/Sync trait markers, nothing in Go's type system stops an agent from sharing mutable memory unsafely across goroutines:

* **Unrecoverable Concurrent Map Panics:** Agents frequently cache computed results inside a plain map\[string\]Val read and written by concurrent HTTP handlers. In Go, concurrent map mutation triggers a **fatal runtime throw** (concurrent map writes) that bypasses recover() middleware and crashes the entire OS process.  
* **Copying** sync **Types by Value:** Passing a struct containing a sync.Mutex, sync.RWMutex, sync.WaitGroup, or sync.Once by value (func (s Service) instead of func (s \*Service)) duplicates the internal lock word on every call, leaving concurrent callers locking independent copies of the mutex.  
* **Misplaced** WaitGroup.Add **and I/O Under Lock:** Agents routinely place wg.Add(1) *inside* the spawned go func() body rather than before the go statement—creating a schedule race where wg.Wait() returns prematurely before any worker increments the counter (a bug class so widespread that Go 1.25 added both a dedicated go vet waitgroup analyzer and WaitGroup.Go to eliminate it). Agents also frequently hold mu.Lock() across slow network RPCs, serializing throughput across unrelated callers.

### **3\. The Typed-**nil **Interface Trap & Zero-Value Blindness**

Internally, Go represents every interface value—including error—as a two-word fat descriptor holding (dynamic type, data pointer). An interface value equals nil **if and only if both words are nil**.

Agents trained on languages with unified null references routinely declare a concrete pointer variable (var validationErr \*ValidationError \= nil), conditionally populate it, and return validationErr directly from a function returning error. Because the returned interface carries (type \= \*ValidationError, data \= nil), callers checking if err \!= nil take the failure branch on a successful call and panic when dereferencing the nil error payload. Conversely, agents also forget which built-in types have non-usable zero values—writing directly into a var m map\[string\]int without make—while simultaneously writing mandatory NewFoo() constructors for structs that could easily work at their zero value.

### **4\. Slice Aliasing Corruption & Backing-Array Pinning**

A Go slice is a three-word header (ptr, len, cap) viewing an underlying array. Agents regularly treat slices as independent copy-on-write lists, causing two subtle memory bugs:

* **Silent** append **Overwrites Across Shared Capacity:** If base := make(\[\]string, 2, 8\) is passed to two branches that each evaluate branchA := append(base, "x") and branchB := append(base, "y"), neither append allocates because capacity exceeds length. Both branches write into index 2 of the *same* backing array, silently corrupting branchA with "y". Agents rarely cap shared slices with three-index expressions (base\[:len(base):len(base)\]) or slices.Clip.  
* **Megabyte Buffer Retention via Tiny Subslices:** When parsing a 16 MB network payload or file buffer, an agent extracting headerID := rawBuf\[8:24\] retains a pointer into rawBuf. As long as headerID lives in an in-memory cache, the garbage collector cannot reclaim the entire 16 MB backing array.

### **5\. Transplanted OOP Ceremonialism & Producer-Side Interface Pollution**

Pre-training corpora heavily weight Java, C\#, and TypeScript enterprise patterns, causing agents to fight Go's structural typing:

* **Java-Style Producer Interfaces:** Agents instinctively generate type OrderRepositoryInterface interface in the exact same package as type OrderRepositoryImpl struct, returning the interface from constructors. In Go, interfaces belong in the *consuming* package where narrow behavioral seams are actually needed; producer-side mega-interfaces obscure concrete types, inhibit compiler devirtualization, and break every mock when a single method is added.  
* **Simulated Inheritance & Getter Noise:** Agents overuse anonymous struct embedding to mimic class inheritance (accidentally exporting internal lock methods like Lock() onto public APIs when embedding sync.Mutex publicly) and clutter structs with GetName() accessors where idiomatic Go uses Name() or direct field access.

### **6\. Invisible Heap Escapes & Boxing Churn**

Go relies on compile-time **escape analysis** to keep short-lived variables on fast, self-cleaning goroutine stacks rather than the garbage-collected heap. Agents routinely defeat escape analysis without realizing it:

* **Pointer Mania on Small Values:** Returning \*UserSummary or \[\]\*MetricPoint for small, immutable structs forces individual heap allocations, fragments CPU cache lines, and multiplies pointer-scanning work during GC mark phases—even under Go 1.26+'s default locality-optimized Green Tea garbage collector.  
* **Interface Boxing and Reflection Hotspots:** Passing concrete primitives through any (interface{}), fmt.Sprintf, or reflection-heavy mappers inside tight inner loops boxes values onto the heap on every iteration.

### **7\. Error-Handling Pathologies: Shadowing,** %v **Erasure, and Dropped Flushes**

Go's explicit if err \!= nil model exposes careless control-flow habits in generated code:

* := **Variable Shadowing:** Inside nested if or switch blocks, agents write conn, err := dialFallback() instead of \=, shadowing an outer conn variable so subsequent code operates on a nil outer handle—or shadowing a named err return parameter before a bare return.  
* **Breaking Error Inspection Chains:** Wrapping errors with fmt.Errorf("query failed: %v", err) instead of %w converts structured sentinel and typed errors into opaque strings, silently breaking errors.Is(err, sql.ErrNoRows) and errors.As upstream. Agents also frequently log an error *and* return it at every layer ("log-and-throw"), producing four noisy log entries per failure, or write defer outFile.Close() on writable files—silently discarding buffered write(2) / fsync errors that surface only on close.

### **8\. Toolchain & Standard-Library Version Lag (Pre-1.22 Habits in a Go 1.27 World)**

Because Go preserves strict backward compatibility, stale idioms compile cleanly without forcing agents to modernize:

* **Obsolete Pre-1.22 Boilerplate:** Agents still emit redundant item := item loop-variable shadow copies inside for loops (solved permanently by Go 1.22 per-iteration loop scoping) and write custom min/max or ptr\[T any\](v T) \*T helpers instead of built-in min/max and Go 1.26's expression-accepting new(int64(300)) builtin.  
* **Missing Modern Language &** std **Capabilities (Go 1.24–1.27):** Agents routinely work around "Go's lack of generic methods" unaware that Go 1.27 supports generic methods on concrete receiver types. They write flaky time.Sleep(100 \* time.Millisecond) concurrency tests instead of deterministic virtual-clock bubbles with Go 1.25's testing/synctest and Go 1.27's httptest.NewTestServer; use legacy for i := 0; i \!= b.N; i++ benchmark loops instead of Go 1.24's compiler-safe for b.Loop(); maintain tools.go blank-import hacks instead of go.mod tool directives; use error-prone runtime.SetFinalizer instead of runtime.AddCleanup; and pull external dependencies for UUIDs, path-traversal sandboxing, or streaming JSON where Go 1.24–1.27 provide uuid, os.Root, and encoding/json/v2 with encoding/json/jsontext.

## **Part II: The POIRE Principles of Masterful Go**

The **POIRE** framework aligns Go's runtime mechanics—contiguous goroutine stacks, escape analysis, Swiss Table maps, and the Green Tea collector—with the clarity and composability that define idiomatic Go engineering.

| Pillar | Core Engineering Dimension | Primary Go Idioms & Mechanisms | Agent Anti-Pattern Eliminated |
| :---- | :---- | :---- | :---- |
| **P — Performant** | Stack-resident execution, zero-allocation hot paths, and GC sympathy | Escape-analysis discipline, TextAppender / BinaryAppender, sync.Pool, pre-sized make, json/jsontext streaming | Heap-escaping \*SmallStruct pointers, fmt.Sprintf in hot loops, GC thrashing |
| **O — Optimal** | Memory packing, pointer-free GC spans, and bounded topologies | Struct field alignment, value slices (\[\]T over \[\]\*T), slices.Clip, bytes.Clone, errgroup.SetLimit, omitzero | Struct padding waste, pinned megabyte buffers, unbounded goroutine storms |
| **I — Idiomatic** | Zero-value design, consumer-defined interfaces, and modern std fluency | Useful zero values, 1–2 method consumer interfaces, %w \+ errors.Is/As, log/slog, new(expr), WaitGroup.Go | Java ServiceImpl hierarchies, typed-nil errors, obsolete v := v shims |
| **R — Refined** | Deterministic lifecycles, race-free concurrency, and hardened boundaries | Scoped context.Context, buffered result channels, os.Root confinement, testing/synctest, goroutineleak pprof | Leaked goroutines on timeout, path-traversal bugs, flaky time.Sleep tests |
| **E — Elegant** | Left-aligned line of sight, orthogonal composition, and minimalism | Guard clauses, io.Reader / io.Writer pipelines, narrow package APIs, declarative table-driven t.Run subtests | Deep if/else pyramids, reflection magic, sprawling util / common packages |

### **P — Performant: Stack Sympathy, Allocation Amortization, & GC Harmony**

In Go, high performance rarely requires unsafe pointer tricks; it comes from cooperating with escape analysis so temporary data stays on the stack and long-lived buffers are amortized:

1. **Pass Values and Append-Style Slices to Stay on the Stack:** Returning concrete structs by value (Point, RecordHeader, netip.Addr) keeps data inline in registers and stack frames. For serialization in hot paths, implement and consume Go 1.24+'s encoding.TextAppender and encoding.BinaryAppender (AppendBinary(b \[\]byte) (\[\]byte, error)) alongside strconv.AppendInt and time.Time.AppendFormat. Appending into a caller-supplied stack array (var scratch \[128\]byte; buf := scratch\[:0\]) eliminates per-item heap allocations completely.  
2. **Pre-Size Collections and Pool Amortized Scratch Buffers:** Always pass known or estimated capacities to make(\[\]T, 0, n) and make(map\[K\]V, n) so Go's runtime allocates the backing array or Swiss Table directory once instead of rehashing repeatedly. For variable-sized request buffers exceeding stack thresholds, recycle \*bytes.Buffer instances through a typed wrapper around sync.Pool—calling buf.Reset() *and* rejecting oversized outlier buffers before Put so a single giant payload never pins megabytes inside the pool permanently.  
3. **Stream Payloads Instead of Materializing** \[\]byte **Blobs:** Connect network sockets, compression, hashing, and JSON parsing via io.Reader/io.Writer and Go 1.27's low-level encoding/json/jsontext streaming tokens rather than calling io.ReadAll on multi-megabyte bodies.  
4. **Verify With** b.Loop() **and** \-benchmem**:** Write microbenchmarks using for b.Loop() { ... } (introduced in Go 1.24), which runs benchmark setup once and prevents the compiler from dead-code-eliminating the benchmark target, pairing every optimization claim with allocs/op and B/op metrics.

Go

```

package telemetry

import (
	"net/netip"
	"strconv"
	"time"
)

// Event uses value types (time.Time, netip.Addr) with zero heap pointers for the payload.
type Event struct {
	Timestamp time.Time
	Source    netip.Addr
	LatencyNS uint64
}

// AppendText implements encoding.TextAppender (Go 1.24+), appending directly
// into dst without fmt.Sprintf boxing or intermediate String allocations.
func (e Event) AppendText(dst []byte) ([]byte, error) {
	dst = e.Timestamp.UTC().AppendFormat(dst, time.RFC3339Nano)
	dst = append(dst, ' ')
	var err error
	dst, err = e.Source.AppendText(dst)
	if err != nil {
		return nil, err
	}
	dst = append(dst, " latency_ns="...)
	dst = strconv.AppendUint(dst, e.LatencyNS, 10)
	return dst, nil
}

// FormatLine formats small events entirely on the stack before writing to w.
func FormatLine(e Event) ([]byte, error) {
	var scratch [128]byte
	buf, err := e.AppendText(scratch[:0])
	if err != nil {
		return nil, err
	}
	return append(buf, '\n'), nil
}

```

### **O — Optimal: Memory Packing, Pointer-Free Spans, & Bounded Topologies**

Where *Performant* optimizes execution speed, *Optimal* minimizes memory footprint, garbage-collector scan graph complexity, and scheduling contention:

1. **Eliminate Pointers from Large In-Memory Stores:** Go's garbage collector scales primarily with the **number of live pointers** it must trace, not raw heap byte size. Storing \[\]OrderLine instead of \[\]\*OrderLine (and replacing internal string/pointer keys in million-entry caches with fixed \[16\]byte UUIDs or integer offsets) marks entire memory spans as noscan, allowing the collector to skip them in $O(1)$ time while Go 1.27's size-specialized allocator handles small objects under 80 bytes up to 30% faster.  
2. **Pack Struct Fields by Decreasing Alignment:** On 64-bit architectures, ordering struct fields as (bool, int64, bool, int64) wastes 14 bytes of alignment padding (32 bytes total), whereas ordering (int64, int64, bool, bool) packs the exact same struct into **24 bytes** (saving 25% RAM across large slices). On serialized structs, prefer Go 1.24+'s json:",omitzero" tag over omitempty so zero-valued structs like time.Time{} are cleanly omitted from wire payloads.  
3. **Unpin Subslices & Clip Shared Capacities:** When retaining a small slice or string extracted from a large read buffer, detach it explicitly via bytes.Clone(buf\[a:b\]) or strings.Clone(s\[a:b\]) so the large buffer can be garbage-collected immediately. When returning an internal slice view to callers who might append to it, bound its capacity with slices.Clip(s) or s\[:len(s):len(s)\] to force a fresh allocation on caller mutation.  
4. **Bound Concurrency & Respect Container Quotas:** Cap parallel fan-out explicitly with errgroup.Group.SetLimit(n) matched to downstream capacity, and avoid hardcoding runtime.GOMAXPROCS(runtime.NumCPU()) in init()—allowing Go 1.25+'s container-aware runtime to honor Linux cgroup CPU bandwidth limits automatically without context-switch thrashing.

### **I — Idiomatic: Zero-Value Design, Consumer Interfaces, & Modern** std **Fluency**

Idiomatic Go honors the language's foundational proverbs while embracing modern standard-library ergonomics:

1. **Make the Zero Value Useful:** Design structs so var limiter RateLimiter or var buf RingBuffer works safely out of the box via lazy initialization or sensible zero defaults, reserving New... constructors for types requiring external dependencies or background lifecycles. Never embed sync.Mutex anonymously; make it an unexported named field (mu sync.Mutex) right above the fields it guards.  
2. **Accept Narrow Interfaces, Return Concrete Types:** Define small 1–2 method interfaces (TokenVerifier, BlobStore) inside the *consumer* package that calls them, making unit testing trivial with 10-line function-field fakes instead of code-generated mock frameworks. Return concrete structs (\*PostgresStore) from constructors so callers retain full access to concrete methods and documentation. Note that even in Go 1.27, concrete types can declare generic methods (func (c \*Client) DecodeAs\[T any\](...)), while interface methods deliberately remain non-generic to preserve dynamic dispatch simplicity.  
3. **Wrap Errors with Context & Inspect Structurally:** Return concrete nil explicitly (return nil, never a typed-nil pointer variable). Annotate operational boundaries with fmt.Errorf("fetch invoice %s: %w", id, err)—describing intent concisely without "failed to" prefixes—so callers can branch via errors.Is and errors.As while logging once at the top-level handler via structured log/slog.LogAttrs.  
4. **Write Modern Go 1.24–1.27:** Use wg.Go(func() { ... }) instead of manual wg.Add(1) / defer wg.Done() ceremonies; pass optional config pointers inline with Go 1.26's new(30 \* time.Second); iterate lazily with iter.Seq range-over-func pipelines (slices.Values, maps.Keys, bytes.SplitSeq); and declare CLI/codegen dependencies via tool directives in go.mod.

### **R — Refined: Lifecycle Ownership, Deterministic Concurrency, & Boundary Hardening**

Refined Go treats failure modes—timeouts, abrupt client disconnects, malicious inputs, and partial shutdowns—with deterministic rigor:

1. **Enforce Structured Goroutine Ownership:** Never launch a goroutine without answering two questions: *How will it be signaled to stop, and what waits for it to exit?* Pass ctx context.Context as the first parameter to every blocking call. Whenever a single-shot child goroutine reports back over a channel alongside a ctx.Done() select, buffer the channel to capacity 1 (make(chan res, 1\)) so the child can always deposit its final value and exit even if the caller already timed out.  
2. **Confine Untrusted Filesystem Paths with** os.Root**:** Never validate user-supplied filenames with string-prefix checks (strings.HasPrefix(filepath.Clean(p), base)), which remain vulnerable to TOCTOU symlink swaps. Open an isolated capability handle via Go 1.24+'s root, err := os.OpenRoot(baseDir) so the OS kernel blocks symlink escapes and .. traversal automatically. Similarly, attach deterministic native resource teardown with runtime.AddCleanup rather than runtime.SetFinalizer (which silently fails on cyclic pointers and delays GC cycles).  
3. **Eliminate Flaky Sleep Tests with** testing/synctest **& Leak Profiles:** Wrap concurrent timeout, retry, ticker, and worker-pool tests in synctest.Test(t, func(t \*testing.T) { ... }) (graduated to GA in Go 1.25, paired with httptest.NewTestServer in Go 1.27). Inside a synctest bubble, time runs on an instant virtual clock that advances deterministically whenever all bubble goroutines become durably blocked, and synctest.Test automatically fails if any goroutine deadlocks or outlives the bubble. Complement test suites in production and CI with Go 1.27's generally available goroutineleak runtime/pprof profile and Go 1.25's low-overhead runtime/trace.FlightRecorder ring buffer.

Go

```

package worker

import (
	"context"
	"errors"
	"sync"
)

// FetchFirst queries replicas concurrently, returning the fastest valid response
// while canceling slower peers and guaranteeing ZERO leaked goroutines before return.
func FetchFirst[T any](ctx context.Context, probe func(context.Context, string) (T, error), endpoints []string) (T, error) {
	var zero T
	if len(endpoints) == 0 {
		return zero, errors.New("no endpoints configured")
	}

	probeCtx, cancel := context.WithCancel(ctx)
	defer cancel()

	// Buffered to len(endpoints) so losing goroutines never block when writing results.
	type outcome struct {
		val T
		err error
	}
	results := make(chan outcome, len(endpoints))

	var wg sync.WaitGroup
	for _, ep := range endpoints {
		// Go 1.25+ WaitGroup.Go eliminates misplaced Add(1) and forgotten Done() bugs.
		wg.Go(func() {
			v, err := probe(probeCtx, ep)
			results <- outcome{val: v, err: err}
		})
	}

	// Ensure all spawned goroutines exit cleanly if the caller cancels early,
	// or swap wg.Wait() out of hot latency path only when bounded by a supervisor.
	defer wg.Wait()

	var errs []error
	for range len(endpoints) {
		select {
		case <-ctx.Done():
			return zero, ctx.Err()
		case res := <-results:
			if res.err == nil {
				cancel() // Immediately signal remaining replicas to abort.
				return res.val, nil
			}
			errs = append(errs, res.err)
		}
	}
	return zero, errors.Join(errs...)
}

```

And testing that concurrency contract deterministically in **under 1 millisecond** using testing/synctest:

Go

```

package worker_test

import (
	"context"
	"errors"
	"testing"
	"testing/synctest"
	"time"

	"example.com/worker"
)

func TestFetchFirstCancelsSlowReplicasWithoutLeaks(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		probe := func(ctx context.Context, ep string) (string, error) {
			if ep == "fast" {
				time.Sleep(10 * time.Millisecond) // Instant virtual clock inside bubble!
				return "ok-from-fast", nil
			}
			// Slow replica waits 30 virtual seconds unless canceled promptly.
			select {
			case <-time.After(30 * time.Second):
				return "late", nil
			case <-ctx.Done():
				return "", ctx.Err()
			}
		}

		got, err := worker.FetchFirst(t.Context(), probe, []string{"slow-1", "fast", "slow-2"})
		if err != nil || got != "ok-from-fast" {
			t.Fatalf("FetchFirst() = (%q, %v), want (\"ok-from-fast\", nil)", got, err)
		}
		// synctest.Test verifies every goroutine in the bubble has exited before returning.
	})
}

```

### **E — Elegant: Line-of-Sight Clarity, Orthogonal Composition, & Minimalism**

Elegance in Go means a reader can open any file in an unfamiliar repository and understand its invariants, failure modes, and data flow from top to bottom on the first read:

1. **Align the Happy Path to the Left Margin ("Line of Sight"):** Handle errors, edge cases, and precondition failures immediately via early return or continue guard clauses, omitting else after any terminating branch. Unindented code represents normal execution; indented blocks represent exceptional handling.  
2. **Compose Orthogonal Standard Primitives:** Build HTTP middleware as func(http.Handler) http.Handler over enhanced standard http.ServeMux routing ("GET /v1/users/{id}"), and build data transformations as composable io.Reader / io.Writer decorators rather than inventing heavy plugin registries or reflection-driven DI frameworks.  
3. **Name by Domain Role, Never by Generic Bucket:** Ban util, common, helpers, and types packages, which turn into cyclic dependency magnets. Name packages with short, singular, lowercase nouns (invoice, token, ledger) and let package qualifiers carry context (invoice.Parse rather than utils.ParseInvoiceFromBytes).  
4. **Keep Table-Driven Tests Data-First:** Express behavioral matrices as declarative slice literals (tests := \[\]struct{ name string; ... }{...}) iterated via t.Run(tc.name, ...), comparing structs cleanly with slices.Equal, maps.Equal, or go-cmp rather than burying failures inside opaque third-party DSL macros.

## **Part III: Operationalizing POIRE for Coding Agents**

Because go build lets subtle defects pass silently, effective Go agent workflows rely on deterministic static analyzers, automated modernizers, and runtime instrumentation gates wired directly into AGENTS.md and CI:

1. **Automate Idiom Modernization with Rewritten** go fix**:** Starting in Go 1.26 and expanded in Go 1.27, go fix ./... runs dozens of official Go-analysis-framework modernizers (atomictypes, slicesbackward, embedlit, unsafefuncs, range\-over-int, min/max, omitzero, and //go:fix inline migrations). Instruct agents to run go fix ./... automatically after edits so pre-1.22 training habits are rewritten into current standard-library idioms with zero hallucination risk.  
2. **Enforce Architectural Guardrails via** golangci-lint**:** Configure strict static analysis to fail the inner loop on silent Go anti-patterns that go build permits:  
3. YAML

```

version: "2"
linters:
  enable:
    - bodyclose      # Catches unclosed http.Response.Body leaks
    - contextcheck   # Flags context.Background() mid-stack when ctx is available
    - copyloopvar    # Catches stale loop-variable shadow copies
    - errcheck       # Forbids silently ignored error returns
    - errorlint      # Enforces %w, errors.Is, and errors.As over == / type switches
    - fatcontext     # Detects nested context wrapping inside loops
    - govet          # Enables shadow, waitgroup, hostport, nilness, and fieldalignment
    - nilerr         # Catches returning nil when err != nil (and typed-nil patterns)
    - noctx          # Forbids http.Get / exec.Command without context.Context
    - perfsprint     # Replaces hot fmt.Sprintf calls with strconv / string concat
    - sloglint       # Enforces structured key-value discipline in log/slog

```

6.   
7. **Mandate Structured JSON Build Loops,** \-race**, & Leak Checks:**  
   * **Low-Noise Agent Feedback:** Have agents invoke go build \-json ./... and go test \-json \-race \-shuffle=on ./... (supported cleanly since Go 1.24), enabling concurrent race detection and randomized test execution order on every run.  
   * **Escape & Leak Auditing:** For performance-sensitive packages, require go build \-gcflags="-m" ./internal/hotpath to confirm zero unintended moved to heap escapes, and assert zero permanently blocked goroutines in integration suites via Go 1.27's runtime/pprof.Lookup("goroutineleak") profile.  
8. **Define Hard Refactor Triggers in** AGENTS.md**:** Instruct the agent to stop and redesign whenever it is about to write a bare go func() without a WaitGroup.Go or errgroup owner, place time.Sleep inside a \_test.go file instead of synctest.Test, define an interface in the same package that implements it, or store pointers inside a slice exceeding 1,000 elements without profiling escape behavior first.

