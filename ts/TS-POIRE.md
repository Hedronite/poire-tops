---
title: "TS-POIRE"
subtitle: "Diagnosis, prognosis and cure for TypeScript that agents write"
type: foundry-doc
status: draft
version: 0.2.0
supersedes: "TS-POIRE sketch, 0.1.0 (2026-11-27)"
domain: foundry
created: "2026-11-28"
updated: "2026-11-28"
owner: "Hedronite"
author: "Claude Code"
acceptance: human
tags: [poire, poire-tops, typescript, web-tops]
---

# TS-POIRE 0.2

*Diagnosis, prognosis and cure for TypeScript that agents write.*

Rust's compiler refuses too much for an agent's patience; Go's refuses too little. TypeScript's refuses exactly what you let it, then vanishes. Every type is erased before the code runs, and the language ships its own way past the checker: `as`, `any`, `!`, `@ts-ignore`. An agent that equates a clean `tsc` with a working program uses those exits whenever the checker stands between it and a green build. The types still compile. They describe a program that does not exist.

Call this **the paper wall**. A wall of types looks like a wall, and against everything the checker can see it holds. Data from the network, the disk, a queue or a dependency's declarations does not come through the checker at all; it walks through the wall where the wall is paper. The cure is to know where the paper is, parse everything that crosses it, and refuse every exit that would cut a new hole.

This document follows [POIRE-TOPS](../POIRE-TOPS.md): diagnosis, prognosis, cure, then prevention and enforcement. It rebuilds the 0.1.0 sketch. The sketch's diagnosis was the strongest of the series; its examples broke the laws it preached (flags T1 to T9 in [the 2026-11-27 assessment](../assessments/2026-11-27-poire-tops.md) §4.3, resolved in §5.2). Every code block below is copied by script from a package that passes its Web-TOPS gate, with the laws layer live.

## 0. Front

### 0.1 Floors

| Item | Version |
|---|---|
| Runtime | Node 26 (the lock's range is `^22.23.4 \|\| ^24.15.0 \|\| >=26`); Bun 1.4.4 installs and runs the gate |
| Compiler | TypeScript 6.0.3, under `web-tops/tsconfig/strict.json` (`strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `erasableSyntaxOnly`, `verbatimModuleSyntax` and the rest of W-04) |
| Runtime dependency | `zod` 4.6.7 |
| Kit | Web-TOPS protocol 0.3.0, `webtops` 0.4.0 from `Hedronite/web-tops` `main` at `33d2d19`, plus the kit patch in §0.2 |
| Class | `ts-library`: coverage floor 85%, CRAP cap 4, `enforce: hard` |

### 0.2 The exemplar package

The exemplars live in this repository at `ts/exemplars/`, a package (`poire-ts`) with its own `web-tops.yaml`, lock and tools. Web-TOPS gates them from `.github/workflows/ts.yml`, which checks the kit out beside this repository at a pinned commit and runs `webtops gate` from the package. The kit is the gate and owns the configuration; this repository holds the code (POIRE-TOPS §11). They were first written as `poire/ts/` inside the kit (web-tops#148) and moved here on 2026-11-28.

The package links the kit (`"web-tops": "link:../../../web-tops"`) instead of installing it, and that is not a choice. Web-TOPS ships its ESLint entry points as TypeScript source, and Node refuses to strip types from a file under `node_modules`. Installed from GitHub, the gate's first step fails with `ERR_UNSUPPORTED_NODE_MODULES_TYPE_STRIPPING` for `node_modules/web-tops/packages/eslint-plugin-webtops/src/index.ts`. A link resolves to a path outside `node_modules`, where Node strips the types (§4.3).

Writing them first inside the kit needed fixes to it, which web-tops#148 carries in commits of its own. The second and third are what let a package below the root of its repository, this one included, run mutation on its diff, so the workflow pins the kit at that PR's head until it merges:

1. Web-TOPS recognised a project that gates itself only under `examples/<name>/`. Anywhere else, the kit's own root gate claims its files: W-04 refuses its fixtures, and the root's mutation diff takes in its sources. The rule now holds for `poire/<name>/` too, in the code (`src/diff/examples.ts`) and in the spec text (§6.4, §6.5, §17).
2. Mutation on the diff could not run in a subdirectory project: `git diff` without `--relative` gave paths from the top of the repository, and the run failed with "could not run poire/ts/src/anomalies.test.ts to find the functions it covers". The diff now runs with `--relative`, and merge-base reads use `<ref>:./<path>`. The node-service example never met this, because it runs no mutation.
3. Mutation on the diff ignored the coverage scope that mutation of the whole project already applied, so a changed `vitest.config.ts` was mutated and every mutant counted as `NoCoverage`. `fromDiff` now filters by the same scope. The kit's own PR changes its root `vitest.config.ts`, so its own gate would have tripped on this.
4. The law-diff job installed the packages of `examples/<name>` but not `poire/<name>`, so it could not read `poire/ts`'s ESLint or tsconfig, and called three surfaces weakened because they were unreadable. It now installs both.

Counter-examples live in `fixtures/lint/`, the data tree Web-TOPS reserves for code that breaks rules on purpose (§17: no ignore entry or tsconfig `exclude` can hide a file from a tool; only `fixtures/` and `probes/` are data). The lint proof in `src/lintproof.test.ts` judges them two ways. ESLint, under the kit's own preset, must report each `// want <rule>` marker and nothing unmarked. The TypeScript compiler, under the kit's strict tsconfig, must report each `// want TS<code>` marker and nothing unmarked. A marker written `// want-below` names the next line, for constructs where Prettier would move an end-of-line comment.

**Conventions.** A fenced code block is an excerpt from the package, its file named above it. Inline code is vocabulary.

### 0.3 Evidence of record

Run on an aarch64 macOS machine, 2026-11-28, from `ts/exemplars/` in this repository, against `origin/main` (the commit before the package was added), with the kit linked at `ba7d462`. The figures are those of the first run, inside the kit, line for line:

```text
webtops gate --max-tier 1        ts-library, enforce: hard        gate passed (exit 0)
  hygiene    pass   eslint (the kit preset), prettier, tsc, dependency-cruiser, publint,
                    attw (esm-only), secretlint, audit, knip, the tool lock
  tests      pass   vitest, shuffled: 28 tests, 4 of them fast-check properties or lint proofs
  coverage   pass   100% of 99 lines in 5 files (floor 85)
  crap       pass   17 functions; highest 4.00 (slowSamples), cap 4
  mutation   pass   83 killed, 0 survived, 0 no-coverage (93 compile errors and 3 runtime
                    errors excluded: mutants the type checker or the runtime refused)
  laws       pass   22 of 22 judged (ts-library)
```

The laws layer judges 22 laws for the class. Six stay `not-evaluated` with their reason stated: W-03, W-33 (no reader yet), W-07, W-08, W-32 (attested, none recorded), and W-12, whose rule `no-await-in-loop` the base preset does not enable (§4.3).

### 0.4 What the gate caught while this was written

1. **An `any` that `tsc` and the tests both passed.** `for await (const chunk of response.body ?? [])` gave every chunk the type `any`, because `undici-types`, the types of Node's own `fetch`, declare `Response.body` as `ReadableStream` with no element type. `restrict-plus-operands`, `no-unsafe-member-access` and `no-unsafe-argument` refused it (W-01, W-06). The cure is TS-02 (§3.1).
2. **Five mutants that survived 100% coverage.** The id regex's `^` and `$` could each be dropped; the brand's name could be emptied; the issue-path separator could change; the decoder's final flush could be deleted; and `error.name === "AbortError"` could become `true`. Each now has a test, or was removed: a brand name that exists only in the type is now a type parameter, with no runtime string to mutate.
3. **Four laws refused the first draft.** W-04 refused the fixtures until they moved into the data tree. W-41 refused eight tools missing from the lock. W-48 asked for two tools the kit's own layers run. `require-await` refused a test helper that had no reason to be `async`.
4. **The kit could not gate the package at all** until the fixes in §0.2.
5. **The kit's own gate then judged the kit patch, and found more.** Its mutation run took in `glob.ts`, because the new `fromDiff` test runs `matchesGlob`, and 15 mutants survived there that the kit's tests had never killed: ten now have tests, and five are equivalent and recorded in the survivor ledger with the reason. law-diff found the package linting with ESLint's `complexity` off where the root holds every file to 4, and three functions were split along a real step to meet it (`classify` gained `tenantOf`). What remains in law-diff is deliberate: the root's dependency-cruiser exclude and knip ignore now name `poire/`, as they name `examples/`, and a maintainer's `protocol-change` label is what excuses that.

## 1. Diagnosis

26 conditions, grouped by pillar in precedence order (POIRE-TOPS §3).

### 1.1 Refined

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| TS-01 | Laundering at the boundary | deficiency | PX-01 | `JSON.parse(text) as T`; `(await res.json()) as T`; `any`; `@ts-ignore` | `as` turns a red squiggle green in one token |
| TS-02 | Inherited `any` | deficiency | PX-01 | `any` that arrives from a dependency's or the platform's declarations, such as `Response.body` | Nobody reads the `.d.ts`; the `any` looks like a real type downstream |
| TS-03 | Unchecked index and `!` | deficiency | PX-01 | `items[0].trim()`; `map.get(id)!` | `strict` alone leaves `noUncheckedIndexedAccess` off; `!` silences the rest |
| TS-04 | Primitive soup | deficiency | none | Ids, money and sanitized text all typed `string` | Structural typing makes every string interchangeable |
| TS-05 | Optional-flag soup | deficiency | none | `{ isLoading: boolean; data?: T; error?: E }`; a `switch` that misses a state | Optional fields are the cheapest model to write |
| TS-06 | Untyped errors | deficiency | none | `catch (e)` used as an `Error`; `throw "boom"`; a new error that drops its `cause` | JavaScript can throw anything, and `e` arrives as `any` in callbacks |
| TS-07 | Floating promise | deficiency | PX-02 | A call to an async function with no `await`; `async` callbacks passed to `forEach` | Promises start eagerly and fail silently |
| TS-08 | Missing cancellation | deficiency | PX-02 | `fetch` with no signal or deadline; timers never cleared | Cancellation is opt-in in JavaScript |
| TS-09 | Nondeterministic test | deficiency | none | Real timers, real network, unseeded randomness in tests | The test passed once on the author's machine |
| TS-10 | Unsound variance | deficiency | none | Method shorthand in interfaces; mutable array parameters | The compiler checks methods bivariantly by design |
| TS-11 | Type theatre | excess | PX-10 | Conditional types three deep; template-literal unions; overload stacks | Type puzzles fill the training data |

### 1.2 Idiomatic

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| TS-12 | Non-erasable syntax | deficiency | PX-04 | `enum`, value `namespace`, parameter properties | Pre-2025 corpora; native type stripping is new |
| TS-13 | Value import of a type | deficiency | PX-04 | `import { User } from "./types.ts"` for a type only | Older module settings never cared |
| TS-14 | Widened literals | deficiency | none | `const routes: Record<string, Route> = {...}` | An annotation looks more careful than `satisfies` |
| TS-15 | Stale narrowing habits | deficiency | PX-04 | `x!` sprayed into closures after a guard | TypeScript before 5.4 lost narrowing in closures |
| TS-16 | Transplanted classes | deficiency | PX-03 | Service classes, decorators and DI containers for plain data and functions | Java and C# corpora |

### 1.3 Elegant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| TS-17 | Arrow code | deficiency | none | Nested `if` trees; long functions branching on everything | Each repair adds a branch |
| TS-18 | Barrel files | deficiency | PX-05 | `index.ts` files that only re-export | Tidier import paths |
| TS-19 | Scar | excess | PX-06 | Helpers extracted only to pass a CRAP cap of 4 | A metric obeyed instead of the domain |

### 1.4 Optimal

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| TS-20 | Unbounded concurrency | deficiency | PX-08 | `Promise.all(items.map(fetch))` over input of any size | `Promise.all` is one line |
| TS-21 | Unbounded input | deficiency | PX-08 | `await res.text()` on a body of any size | The test body is always small |
| TS-22 | Quadratic accumulation | deficiency | PX-07 | `reduce((acc, x) => ({ ...acc, [x.id]: x }), {})`; `[...acc, x]` in a loop | Immutable-update habits from reducers |
| TS-23 | Speculative performance | excess | PX-09 | Hand-tuned caches, typed arrays and object pools with no measurement | The sketch's P and O sections, read as defaults |

### 1.5 Performant

| id | Condition | Direction | PX | Signs | Cause |
|---|---|---|---|---|---|
| TS-24 | Sequential waterfall | deficiency | none | `for (const id of ids) await fetch(id)` for independent calls | A loop is the obvious shape |
| TS-25 | Unstable object shapes | deficiency | none | Keys added conditionally; `delete obj.key` on hot objects | Optional keys read as tidy |
| TS-26 | Lost counts in a pipeline | deficiency | none | Side effects inside lazy `filter` or `map`; counts that stop at a `take` | The sketch's own example |

## 2. Prognosis

| id | If left | Forecast by | Matters most in |
|---|---|---|---|
| TS-01 | A wrong shape travels five layers and fails far from where it entered | W-01, W-02, W-06 | Every boundary |
| TS-02 | The same, from a declaration nobody chose | W-01's `no-unsafe-*` rules, at the first use | Code over platform and dependency APIs |
| TS-03 | `TypeError: Cannot read properties of undefined` in production | W-02, W-04 | Data access |
| TS-04 | Ids swapped at a call site, passing review and tests | None mechanical; the brand makes it a compile error | Multi-tenant code |
| TS-05 | Impossible states rendered or persisted | W-10 (exhaustive `switch`) | State machines, UI state |
| TS-06 | Errors with no stack and no cause; handlers that crash handling | W-13, W-14 | Everywhere |
| TS-07 | Unhandled rejections that end the process; work that silently never finished | W-11 | Services |
| TS-08 | Requests that outlive their callers and pile up | None | Services and clients |
| TS-09 | Flaky CI | W-33 (no reader yet) | Async code |
| TS-10 | A handler typed for one event called with another | None in the kit; `method-signature-style` proven here | Public interfaces |
| TS-11 | Types nobody can read, and TS2589 at the next change | W-09 | Libraries |
| TS-12 | `ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX` under native type stripping | W-05 (`erasableSyntaxOnly`) | Code run without a build |
| TS-13 | A runtime import of something that does not exist at runtime | W-15 | Native ESM |
| TS-14 | Typos in keys that the type no longer catches | W-08 (attested) | Config and route tables |
| TS-15 | `!` that outlives the guard it relied on | W-02 | Callbacks |
| TS-16 | Control flow hidden in containers; tests that need a framework | None | Services |
| TS-17 | CRAP over the cap; tests multiply | CRAP (cap 4) | Everywhere |
| TS-18 | Cold starts that load the world; cycles at startup | W-16 (cycles), W-48 (unused) | Libraries, serverless |
| TS-19 | More functions, the same risk | Review | Code under a low CRAP cap |
| TS-20 | Exhausted sockets and rate limits under large input | W-12 (soft) | Batch work |
| TS-21 | Memory exhaustion from one response | None | Clients and services |
| TS-22 | Quadratic time and garbage on large input | None | Data shaping |
| TS-23 | Complexity with no measured payoff | Review against budgets | Everywhere |
| TS-24 | Latency that is the sum of every call instead of the slowest | `no-await-in-loop` (W-12, off in the preset) | Clients |
| TS-25 | Megamorphic property access in hot loops | None | Hot paths |
| TS-26 | Reports whose numbers are wrong | None; a property test (§3.5) | Analytics, metrics |

## 3. Cure

### 3.1 Refined

**TS-01 laundering at the boundary.** Parse untrusted input once, with a schema, and derive the static type from the schema, so the check and the type cannot drift apart. The type of `Order` below is `z.infer` of the schema that checks it. No `as` appears anywhere in the package. This answers the sketch's flags T2 and T5, whose examples cast where they claimed to narrow.

*Excerpt from `ts/exemplars/src/order.ts`:*

```ts
export const OrderSchema = z.discriminatedUnion("status", [
  z.object({ ...base, status: z.literal(OrderStatus.Pending) }),
  z.object({ ...base, status: z.literal(OrderStatus.Shipped), tracking: z.string().min(1) }),
  z.object({ ...base, status: z.literal(OrderStatus.Cancelled), reason: z.string().min(1) }),
]);
export type Order = z.infer<typeof OrderSchema>;
```

*Excerpt from `ts/exemplars/src/order.ts`:*

```ts
export function parseOrder(raw: unknown): Result<Order, readonly string[]> {
  const parsed = OrderSchema.safeParse(raw);
  if (parsed.success) {
    return ok(parsed.data);
  }
  return err(
    parsed.error.issues.map((issue) => `${String(issue.path[0] ?? "(root)")}: ${issue.message}`),
  );
}
```

The counter-example casts `JSON.parse` to the type it hopes for. `consistent-type-assertions` reports it; W-02 refuses every `as` except `as const`.

**TS-02 inherited `any`.** Treat a dependency's declarations as one more boundary. `Response.body` is declared `ReadableStream` with no element type, so iterating it yields `any`. Take the chunks as `unknown` and check each one. The check is what the platform promises (bytes), stated where the compiler can hold you to it.

*Excerpt from `ts/exemplars/src/http.ts`:*

```ts
export async function readLimited(
  body: AsyncIterable<unknown> | Iterable<unknown> | null,
  maxBytes: number,
): Promise<string | undefined> {
  const decoder = new TextDecoder();
  const parts: string[] = [];
  let size = 0;
  for await (const chunk of body ?? []) {
    const bytes = asBytes(chunk);
    size += bytes.byteLength;
    if (size > maxBytes) {
      return undefined;
    }
    parts.push(decoder.decode(bytes, { stream: true }));
  }
  parts.push(decoder.decode());
  return parts.join("");
}
```

*Excerpt from `ts/exemplars/src/http.ts`:*

```ts
function asBytes(chunk: unknown): Uint8Array {
  if (chunk instanceof Uint8Array) {
    return chunk;
  }
  throw new TypeError("a body chunk is not bytes");
}
```

**TS-04 primitive soup.** Brand identifiers in the schema. `CustomerId` is a `string` that only `CustomerId.parse` produces, and the brand's name is a type parameter, so it costs nothing at run time. This is the sanctioned brand form the assessment asked Web-TOPS for (flag T4): W-02 refuses `raw as TenantId`, and a schema brand needs no assertion.

*Excerpt from `ts/exemplars/src/order.ts`:*

```ts
export const CustomerId = z
  .string()
  .regex(/^cus_[a-z0-9]{8}$/)
  .brand<"CustomerId">();
export type CustomerId = z.infer<typeof CustomerId>;
```

A test keeps the brand honest. If the brand stopped working, the `@ts-expect-error` would be unused, which is itself a compile error.

*Excerpt from `ts/exemplars/src/order.test.ts`:*

```ts
  it("will not take a plain string where a CustomerId belongs", () => {
    // @ts-expect-error -- a plain string is not a CustomerId; only CustomerId.parse makes one
    expect(ordersOf("cus_abcd1234", orders)).toEqual(["a"]);
  });
```

**TS-05 optional-flag soup.** One shape per state, keyed by a literal discriminant, and an exhaustive `switch` over it. A fourth state is a compile error inside `describe`, because the function would fall off its end.

*Excerpt from `ts/exemplars/src/order.ts`:*

```ts
export function describe(order: Order): string {
  switch (order.status) {
    case "pending":
      return `${order.id}: ${NEXT_ACTION.pending}`;
    case "shipped":
      return `${order.id}: shipped, tracking ${order.tracking}`;
    case "cancelled":
      return `${order.id}: cancelled, ${order.reason}`;
  }
}
```

**TS-06 untyped errors.** Caught values are `unknown`; failures a caller must branch on are a typed union, not a thrown string. `fetchJson` never throws: it returns a `FetchError`, and a network failure keeps its cause. The counter-examples throw a string, read `.message` off an untyped `catch` parameter, and wrap an error without its `cause`; `only-throw-error`, `use-unknown-in-catch-callback-variable` with `no-unsafe-member-access`, and ESLint's own `preserve-caught-error` report them.

**TS-07 floating promise and TS-20 unbounded concurrency.** Every promise is awaited by someone. `mapLimit` runs at most `limit` calls at once, keeps input order, and on the first failure stops starting work, aborts the running calls' signal, and waits for every one of them before it rejects. No call outlives the function.

*Excerpt from `ts/exemplars/src/pool.ts`:*

```ts
export async function mapLimit<T, U>(
  items: Iterable<T>,
  limit: number,
  fn: (item: T, signal: AbortSignal) => Promise<U>,
  signal: AbortSignal = new AbortController().signal,
): Promise<U[]> {
  const stop = new AbortController();
  const live = AbortSignal.any([signal, stop.signal]);
  const queue = Array.from(items).entries();
  const results: U[] = [];

  const worker = async (): Promise<void> => {
    live.throwIfAborted();
    const next = queue.next();
    if (next.done === true) {
      return;
    }
    const [index, item] = next.value;
    results[index] = await fn(item, live);
    return worker();
  };

  const workers = Array.from({ length: Math.max(1, Math.floor(limit)) }, worker);
  try {
    await Promise.all(workers);
  } catch (error: unknown) {
    stop.abort(error);
    await Promise.allSettled(workers);
    throw error;
  }
  return results;
}
```

The evidence uses fake timers, so it is exact: seven one-second calls at a limit of three finish at 3,000 ms and not at 2,999, with a peak of three in flight.

*Excerpt from `ts/exemplars/src/pool.test.ts`:*

```ts
  it("overlaps independent calls up to the limit, and no further", async () => {
    vi.useFakeTimers();
    const { state, run } = tracker();
    let settled = false;
    const done = mapLimit([1, 2, 3, 4, 5, 6, 7], 3, (n, signal) => run(n, signal)).finally(() => {
      settled = true;
    });
    await vi.advanceTimersByTimeAsync(2999);
    expect(settled).toBe(false);
    await vi.advanceTimersByTimeAsync(1);
    expect(await done).toEqual([2, 4, 6, 8, 10, 12, 14]);
    expect(state.peak).toBe(3);
  });
```

**TS-08 missing cancellation and TS-21 unbounded input.** Every request has a deadline of its own and honours the caller's signal, whichever comes first; the timer is cleared on every path; the body is read only up to its limit.

*Excerpt from `ts/exemplars/src/http.ts`:*

```ts
export async function fetchJson<T>(
  url: string,
  schema: z.ZodType<T>,
  options: FetchOptions,
): Promise<Result<T, FetchError>> {
  const deadline = new AbortController();
  const timer = setTimeout(() => {
    deadline.abort();
  }, options.timeoutMs);
  const signal = AbortSignal.any([deadline.signal, options.signal ?? new AbortController().signal]);
  try {
    const response = await options.fetch(url, { signal });
    return await decode(response, schema, options.maxBytes);
  } catch (error: unknown) {
    return err(classify(error, deadline.signal, options.timeoutMs));
  } finally {
    clearTimeout(timer);
  }
}
```

**TS-09 nondeterministic test.** `fetch` is a parameter, so no test touches the network, and time is faked, so the deadline test checks the exact millisecond: nothing at 999 ms, a timeout at 1,000.

*Excerpt from `ts/exemplars/src/http.test.ts`:*

```ts
  it("gives up at its own deadline", async () => {
    vi.useFakeTimers();
    const pending = fetchJson("u", Rate, options(hanging));
    await vi.advanceTimersByTimeAsync(999);
    let settled = false;
    void pending.then(() => {
      settled = true;
    });
    await vi.advanceTimersByTimeAsync(0);
    expect(settled).toBe(false);
    await vi.advanceTimersByTimeAsync(1);
    expect(await pending).toEqual({ ok: false, error: { kind: "timeout", afterMs: 1000 } });
  });
```

**TS-10 unsound variance.** Declare function members as properties (`readonly onEvent: (e: Event) => void`), which the compiler checks soundly, and take `readonly T[]` where a function only reads. Every exemplar parameter that receives a list is `readonly`. The counter-example's method shorthand is reported by `method-signature-style`, which TS-POIRE proposes for the preset.

**TS-03 unchecked index and `!`, and TS-11 type theatre.** The strict tsconfig turns on `noUncheckedIndexedAccess`; the compiler proof shows it refusing `const name: string = names[0]` (TS2322). The exemplars index nothing they have not checked, and use no conditional types at all: `z.infer` derives every type that would otherwise need one.

### 3.2 Idiomatic

**TS-12 non-erasable syntax.** Write only syntax that type stripping can erase. An enum becomes a frozen-shape object and a union of its values.

*Excerpt from `ts/exemplars/src/order.ts`:*

```ts
export const OrderStatus = {
  Pending: "pending",
  Shipped: "shipped",
  Cancelled: "cancelled",
} as const;
export type OrderStatus = (typeof OrderStatus)[keyof typeof OrderStatus];
```

The compiler proof holds the strict tsconfig to its refusals: an `enum`, a value `namespace` and a parameter property each give TS1294 under `erasableSyntaxOnly`.

*Excerpt from `ts/exemplars/fixtures/lint/erasable.ts`:*

```ts
// TS-12: an enum emits runtime code, so Node's type stripping cannot run it.
// want-below TS1294
export enum Color {
  Red,
}
```

`as const` gives a read-only type; it freezes nothing at run time. The sketch called it a frozen object (flag T7). It is not one.

**TS-13 value import of a type.** `import type`, or an inline `type` specifier, as `order.ts` does with `Result`. `consistent-type-imports` reports the counter-example; under `verbatimModuleSyntax` the compiler would too.

**TS-14 widened literals.** `satisfies` checks a table against a type and keeps its literal keys and values.

*Excerpt from `ts/exemplars/src/order.ts`:*

```ts
export const NEXT_ACTION = {
  pending: "collect payment",
  shipped: "wait for delivery",
  cancelled: "refund the payment",
} as const satisfies Record<OrderStatus, string>;
```

**TS-15 stale narrowing habits.** Since TypeScript 5.4, narrowing survives into closures created after the last assignment, so `x!` inside a callback after a guard is usually unnecessary. Where a `let` is reassigned later, bind the narrowed value to a `const`. The sketch's claim that closures always lose narrowing is out of date (flag T8).

**TS-16 transplanted classes.** Plain data and functions. The package has no class at all: its state is in closures (`mapLimit`'s queue) and its data in readonly records.

### 3.3 Elegant

**TS-17 arrow code.** The CRAP cap for `ts-library` is 4, which allows three decisions per function at full coverage, and the kit's ESLint holds `complexity` to 4 as well, counting `??` where CRAP discounts it. The package meets both without a split made for the metric: the highest CRAP is `slowSamples`, at exactly 4. Where a function had five decisions, the fix was a real name for a real step (`classify`, then `tenantOf`, "the tenant of a row that can be judged"), not `slowSamples_part_2`.

**TS-18 barrel files.** The package has no `index.ts`. `package.json` exports each module by subpath, so a caller loads only what it imports.

*Excerpt from `ts/exemplars/package.json`:*

```json
  "exports": {
    "./order": {
      "types": "./src/order.ts",
      "default": "./src/order.ts"
    },
    "./http": {
      "types": "./src/http.ts",
      "default": "./src/http.ts"
    },
    "./pool": {
      "types": "./src/pool.ts",
      "default": "./src/pool.ts"
    },
    "./anomalies": {
      "types": "./src/anomalies.ts",
      "default": "./src/anomalies.ts"
    },
    "./package.json": "./package.json"
  },
```

**TS-19 scar.** None in the package; see TS-17.

### 3.4 Optimal

**TS-22 quadratic accumulation.** Mutate one local collection, then return it. `byTenant` builds one `Map` in place; the spread-in-`reduce` form copies the whole accumulator for every row. No linter in the kit sees the spread form, so it stays guidance (§4.3).

*Excerpt from `ts/exemplars/src/anomalies.ts`:*

```ts
export function byTenant(samples: readonly Sample[]): ReadonlyMap<string, readonly Sample[]> {
  const index = new Map<string, Sample[]>();
  for (const sample of samples) {
    const list = index.get(sample.tenantId);
    if (list === undefined) {
      index.set(sample.tenantId, [sample]);
    } else {
      list.push(sample);
    }
  }
  return index;
}
```

**TS-20** and **TS-21** are cured in §3.1. **TS-23 speculative performance:** the package has no cache, pool or typed-array trick, and no budget that would justify one.

### 3.5 Performant

**TS-26 lost counts in a pipeline, TS-25 unstable shapes and TS-24 sequential waterfall.** The sketch's `normalizeTopAnomalies` counted dropped rows by a side effect inside a lazy `filter` ahead of `take(limit)`, so it stopped counting at the limit; run, it reported 0 dropped of 3 (flag T1). One explicit pass counts every row, and a fourth count says what the limit kept out.

*Excerpt from `ts/exemplars/src/anomalies.ts`:*

```ts
export function slowSamples(
  rows: Iterable<RawSample>,
  thresholdMs: number,
  limit: number,
): Anomalies {
  const slow: Sample[] = [];
  const counts = { invalid: 0, fast: 0, overLimit: 0 };
  for (const row of rows) {
    const verdict = classify(row, thresholdMs);
    if (typeof verdict === "string") {
      counts[verdict] += 1;
    } else if (slow.length < limit) {
      slow.push(verdict);
    } else {
      counts.overLimit += 1;
    }
  }
  return { slow, ...counts };
}
```

Every `Sample` is built with all three keys, `errorCode` included when it is `undefined`, so every sample has one shape. The sketch's `?? undefined` did nothing and is gone (flag T3).

*Excerpt from `ts/exemplars/src/anomalies.ts`:*

```ts
function classify(row: RawSample, thresholdMs: number): Sample | "invalid" | "fast" {
  const tenant = tenantOf(row);
  if (tenant === undefined) {
    return "invalid";
  }
  return row.ms < thresholdMs
    ? "fast"
    : { tenantId: tenant, latencyMs: row.ms, errorCode: row.err };
}
```

A property holds the counts to the whole input for every generated case: nothing is lost, the limit is respected, and input order is kept.

*Excerpt from `ts/exemplars/src/anomalies.test.ts`:*

```ts
  it("accounts for every row, keeps input order, and never exceeds the limit", () => {
    const row = fc.record(
      {
        tenant: fc.constantFrom("a", "b", ""),
        ms: fc.oneof(fc.integer({ min: 0, max: 200 }), fc.constant(Number.NaN)),
        err: fc.constantFrom("E1", "E2"),
      },
      { requiredKeys: ["ms"] },
    );
    fc.assert(
      fc.property(
        fc.array(row),
        fc.integer({ min: 0, max: 200 }),
        fc.nat(5),
        (rows, threshold, limit) => {
          const result = slowSamples(rows, threshold, limit);
          expect(result.slow.length + result.invalid + result.fast + result.overLimit).toBe(
            rows.length,
          );
          expect(result.slow.length).toBeLessThanOrEqual(limit);
          const kept = rows.filter(
            (r) => (r.tenant ?? "") !== "" && Number.isFinite(r.ms) && r.ms >= threshold,
          );
          expect(result.slow.map((s) => s.latencyMs)).toEqual(
            kept.slice(0, limit).map((r) => r.ms),
          );
        },
      ),
    );
  });
```

**TS-24** is cured by `mapLimit` (§3.1). The counter-example awaits independent saves one by one; `no-await-in-loop` reports it, but only with the rule switched on, which the kit's base preset does not do (§4.3).

## 4. Prevention and enforcement

### 4.1 The map

*Today* names what judges the condition in the kit, on this class, now. *Proven here* names what the lint proof or a test holds live.

| id | Today | Proven here | Bezel trigger | Status |
|---|---|---|---|---|
| TS-01 | W-01, W-02, W-06 | `consistent-type-assertions`, `no-explicit-any`, `ban-ts-comment` | `as` other than `as const`; `any`; `@ts-ignore` | judged |
| TS-02 | W-01's `no-unsafe-*` rules at first use | the `readLimited` tests | iterating or indexing a value from a dependency's types without a check | judged at use |
| TS-03 | W-02, W-04 | `no-non-null-assertion`; TS2322 in the compiler proof | `!`; `[0]` on a list | judged |
| TS-04 | none | the `@ts-expect-error` test | two `string` parameters that are ids | guidance |
| TS-05 | W-10 | `switch-exhaustiveness-check` | an object type with more than one optional status flag | judged |
| TS-06 | W-13, W-14 | `use-unknown-in-catch-callback-variable`, `no-unsafe-member-access`, `only-throw-error`, `preserve-caught-error` | `catch (e)`; `throw` of a non-`Error` | judged |
| TS-07 | W-11 | `no-floating-promises`, `no-misused-promises` | an async call with no `await`; `forEach(async` | judged |
| TS-08 | none | the deadline and abort tests | `fetch(` with no `signal` | gap: Web-TOPS PM |
| TS-09 | W-33, no reader yet | fake timers and injected `fetch` | `setTimeout` or `fetch` in a test with real timers | at M5 |
| TS-10 | none | `method-signature-style` | method shorthand in an `interface` | gap: Web-TOPS PM |
| TS-11 | W-09 | none | a conditional type in a public signature | judged |
| TS-12 | W-05 | TS1294 in the compiler proof | `enum`, `namespace`, `constructor(private` | judged |
| TS-13 | W-15 | `consistent-type-imports` | a value import used only as a type | judged |
| TS-14 | W-08, attested | none | a type annotation on a literal table | attested |
| TS-15 | W-02 | none | `!` inside a closure after a guard | judged by W-02 |
| TS-16 | none | none | `class` for data; a decorator | guidance |
| TS-17 | CRAP, cap 4 | the gate's CRAP layer | nesting past three levels | judged |
| TS-18 | W-16, W-48 | none | an `index.ts` of re-exports | judged in part |
| TS-19 | review | none | helpers named `*Part2` | guidance |
| TS-20 | W-12, soft | the peak-concurrency test | `Promise.all(` over a mapped input | judged in part |
| TS-21 | none | the limit tests | `.text()`, `.json()` on a response | gap: Web-TOPS PM |
| TS-22 | none | none | a spread of the accumulator inside `reduce` | gap: Web-TOPS PM |
| TS-23 | review against budgets | none | a cache or pool off a declared hot path | guidance |
| TS-24 | W-12, rule off in the preset | `no-await-in-loop` | `await` inside `for` over independent work | gap: Web-TOPS PM |
| TS-25 | none | none | `delete obj.`; keys added conditionally | guidance |
| TS-26 | none | a fast-check property | a side effect inside `filter` or `map` | guidance |

### 4.2 Bezel

The triggers in §4.1 key on tokens in the diff, as Rust-POIRE's and Go-POIRE's do, and need the same writer mode.

### 4.3 Routed to owners

To the Web-TOPS PM, with the PR:

1. **The kit patch in §0.2**, in commits of its own: `poire/<name>` gates itself as `examples/<name>` does; the diff runs with `--relative`; mutation on the diff is held to the coverage scope; law-diff installs `poire/<name>`. It changes protocol wording in §6.4, §6.5 and §17, and law-diff reports two deliberate weakenings (dependency-cruiser's exclude and knip's ignore name `poire/`), so it needs the `protocol-change` label from a maintainer. The exemplars no longer need its `poire/<name>` half, since they moved to the hub (§0.2). The `--relative` and coverage-scope fixes are what any project below the root of its repository needs, the hub's included.
2. **`glob.ts` had 15 mutants its tests never killed,** found when this PR's test first ran it under the diff gate. Ten are killed here; five are equivalent and in the ledger.
3. **`webtops init --class ts-library` writes CRAP, mutation and laws off**, "until M2" and "until M3", though both have landed and the kit runs all three on itself. The profile `profiles/ts-library.yaml` still carries the milestone reasons.
4. **W-12 names `no-await-in-loop`, and the base preset does not enable it.** The gate reports this honestly (`no-await-in-loop is not enabled for any file the project lints`). Candidate: enable it, with the acknowledgement path W-12 already defines.
5. **Candidate rules proven live here:** `method-signature-style` (TS-10). Conditions with no rule yet: fetch without a signal (TS-08), unbounded body reads (TS-21), accumulator spreads in `reduce` (TS-22).
6. **`undici-types` declares `Response.body` as `ReadableStream<any>`.** W-01 catches its use; a note in the kit's guidance would save every adopter the same discovery.
7. **The two-level `extends` chain `init` writes** (`tsconfig.json` to `tsconfig.strict.json` to the preset) is followed by Vite when a parent project references the package. Extending the preset directly, as `examples/node-service` does, avoids a resolution failure when the package is not installed.
8. **Web-TOPS cannot run from `node_modules`.** Its `./eslint` export and the plugin it loads are TypeScript source, and Node will not strip types under `node_modules`, so an adopter who installs the kit, from the registry or from GitHub, fails at the first ESLint run with `ERR_UNSUPPORTED_NODE_MODULES_TYPE_STRIPPING`. Every project that runs the kit today links it, the kit's own `examples/` included, which is why nobody met this. Candidate: ship compiled JavaScript for every export Node loads, as the plugin's `dist/` already is for its `main`.

## 5. Appendix

### 5.1 Fixture map

| File | Conditions |
|---|---|
| `src/order.ts` | TS-01, TS-04, TS-05, TS-12, TS-14 |
| `src/http.ts` | TS-01, TS-02, TS-06, TS-08, TS-21 |
| `src/pool.ts` | TS-07, TS-20, TS-24 |
| `src/anomalies.ts` | TS-17, TS-22, TS-25, TS-26 |
| `src/result.ts` | TS-06 |
| `fixtures/lint/counter.ts` | TS-01, TS-03, TS-05, TS-06, TS-07, TS-10, TS-13, TS-24 |
| `fixtures/lint/erasable.ts` | TS-03, TS-12 |

### 5.2 Changes from 0.1.0

The sketch's eight failure modes become 26 conditions; "inherited `any`" (TS-02) is new, found by the gate while these exemplars were written. The sketch's central claim is kept and made the frame: TypeScript's types are erased, so the boundary is where the program is decided. Its Part III tsconfig and lint lists are replaced by the kit's own configuration, which this document cites and never restates.

| Flag | Resolution |
|---|---|
| T1 | One explicit pass; every row counted; a property over generated input |
| T2 | No `as`: schema parse at the boundary; no non-predicate "narrowing" |
| T3 | The no-op `?? undefined` is gone |
| T4 | The brand comes from the schema, with no assertion. This is the sanctioned form Web-TOPS needed |
| T5 | Rows come through a schema, not a hand-written guard |
| T6 | The kit's strict tsconfig, cited; the compiler proof holds its refusals |
| T7 | `as const` is described as read-only typing, not freezing |
| T8 | Closure narrowing restated for TypeScript 5.4 and later |
| T9 | Unchecked runtime and compiler claims dropped; the floors are what ran |

### 5.3 For 0.3

1. Exemplars for TS-16 and TS-25, if a form worth showing exists.
2. A `web-app` or `astro-site` exemplar, for the rendered-interface laws (W-20 to W-30, W-42 to W-46), once M4 and M5 land.
3. The Bezel triggers in code.

Draft 0.2.0, filed 2026-11-28 by Claude Code for the owner's acceptance; the exemplars moved into this repository, at `ts/exemplars/`, the same day. The kit patch waits on web-tops#148. Read §0.4 first.
