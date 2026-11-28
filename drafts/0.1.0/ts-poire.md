> First-draft sketch, version 0.1.0, kept as filed. It is superseded where a 0.2 exists, and its examples carry the defects listed in [the 2026-11-27 assessment](../../assessments/2026-11-27-poire-tops.md) §4.

# **Autonomous Agents and the Craft of TypeScript: Failure Modes & The POIRE Principles**

Where Rust confronts autonomous coding agents with an uncompromising borrow checker that triggers greedy .clone() patching, and Go lulls them with deceptive compile-time permissiveness that hides runtime concurrency hazards, TypeScript sets a third, uniquely treacherous trap: **unsound structural erasure**. TypeScript pairs a Turing-complete, structurally subtyped static type system with intentional soundness compromises and **total runtime type erasure**—every interface, generic constraint, and union narrows down to untyped ECMAScript before a single instruction executes on V8, JavaScriptCore, or Node.js.

When an agent equates a clean tsc \--noEmit exit code with runtime truth, it treats the type checker as an obstacle to silence with as assertions, any escapes, non-null \! operators, and unvalidated JSON.parse casts. The result is "type-laundered" software: code whose static types are compile-time fiction, whose inconsistent object shapes deoptimize JIT inline caches, and whose legacy syntax crashes modern type-stripping runtimes. Pairing an autopsy of these failure modes with a rigorous engineering standard, Part II adapts the **POIRE** framework—the exact five-letter dictionary anagram of E-P-I-O-R (**P**erformant, **O**ptimal, **I**diomatic, **R**efined, **E**legant)—to the TypeScript 6.0 / 7.0 and native ESM execution era.

## **Part I: Enumerating & Elucidating Coding Agents' Struggles with TypeScript**

### **1\. Type Laundering at I/O Boundaries (**as T**,** any **Contagion, & Non-Null** \!**)**

Unlike Rust's serde or Go's reflection-backed json.Unmarshal, writing const user \= (await res.json()) as User in TypeScript performs **zero** runtime verification. Agents routinely launder untrusted external data across trust boundaries:

* **Unvalidated Deserialization Casts:** Agents cast fetch() responses, JSON.parse() outputs, req.body payloads, database driver rows, and process.env lookups directly into domain interfaces. When an upstream API renames a field or returns null, the corrupted object passes silently through five internal layers before exploding with TypeError: Cannot read properties of undefined far from the ingestion boundary.  
* **Silent** any **Infection & Double-Assertion Escapes:** Many built-in standard-library signatures (JSON.parse, Response.prototype.json) historically return any, which disables type-checking on every downstream variable touched by that value unless assigned immediately to unknown. Furthermore, when two generic types refuse to unify, agents routinely reach for value as unknown as TargetType, trailing non-null assertions (map.get(id)\!), or file-wide @ts-ignore comments—destroying type soundness solely to turn red squiggles green.

### **2\. Unsound Variance, Unchecked Indexing, & Structural Duck-Typing Leaks**

TypeScript deliberately trades strict mathematical soundness for JavaScript ergonomics, creating blind spots that agents rarely account for:

* **Out-of-Bounds** undefined **Blindness:** Even though TypeScript 6.0 and 7.0 enable strict: true by default, strict **still** omits noUncheckedIndexedAccess. Consequently, indexing const first \= items\[0\] on string\[\] or const entry \= dict\[key\] on Record\<string, Item\> resolves statically to string and Item rather than string \| undefined and Item \| undefined. Agents routinely call items\[0\].trim() on potentially empty arrays without narrowing first.  
* **Method Bivariance & Mutable Array Covariance:** Under strictFunctionTypes, property function syntax (readonly onEvent: (e: MouseEvent) \=\> void) is safely contravariant, whereas method shorthand syntax (onEvent(e: MouseEvent): void) remains intentionally **bivariant**. Similarly, Dog\[\] is assignable to Animal\[\], allowing a helper to .push(new Cat()) into a Dog\[\] unless the parameter is typed as readonly Animal\[\].  
* **Open Structural Objects & Excess-Property Bypass:** TypeScript types are open, not sealed. Fresh object literals trigger excess-property checks, yet assigning a wider object to an intermediate variable before passing it to fn(opts: Options) succeeds cleanly. Agents iterating Object.keys(opts) or spreading { ...opts } into SQL queries or DOM props inadvertently leak unexpected runtime properties.

### **3\. Type-Level Gymnastics & Inference Complexity Explosions**

Pre-training corpora include thousands of "type-level programming" puzzles, tempting agents to solve straightforward data-modeling problems with intricate metaprogramming:

* **Distributive Conditional & Template-Literal Blowups:** Agents construct deeply nested recursive conditional types, cartesian-product template literal unions, and six-signature function overloads where a two-field discriminated union or simple generic constraint would suffice.  
* TS2589 **& Opaque Hover Signatures:** Exponential union distributions trigger TS2589: Type instantiation is excessively deep and possibly infinite, break isolatedDeclarations compatibility across monorepo boundaries, and cause downstream call-site errors to print 80-line expanded structural diffs that consume the agent's context window.

### **4\. The Erasable-Syntax & Toolchain Split (TS 6.0/7.0 \+ Native Node Type Stripping)**

Between 2025 and 2026, the TypeScript ecosystem underwent its largest architectural shift since 2012—catching static pre-training priors severely off guard:

* **Native Type Stripping Failures (**ERR\_UNSUPPORTED\_TYPESCRIPT\_SYNTAX**):** Node.js executes .ts files natively without flags by replacing erasable type syntax with whitespace (on by default since Node 22.18/23.6, marked stable in Node 24.12+ and Node 26, which removed \--experimental-transform-types altogether). Agents trained on older codebases emit runtime-generating TypeScript features—enum, runtime namespace, and constructor(public readonly svc: Svc) parameter properties—that throw immediate syntax errors under native execution.  
* **Missing** import type **Runtime Crashes:** Because native type strippers erase syntax per-file without cross-file symbol resolution, writing import { User } from "./types.ts" instead of import type { User } from "./types.ts" leaves a live ESM import { User } statement at runtime that crashes with a missing-export SyntaxError.  
* **TS 6.0 Bridge Defaults & TS 7.0 Go-Compiler Shifts:** TypeScript 6.0 (the final JS-based release) and TypeScript 7.0 (Project Corsa, the native Go rewrite of tsc delivering 8x–12x faster builds) flipped core defaults: strict: true, module: "esnext", types: \[\] (no longer auto-loading every @types/\* package in node\_modules), rootDir: "./", and noUncheckedSideEffectImports: true, while removing target: "es5", moduleResolution: "classic", and import ... assert { type: "json" }. Agents still generate deprecated tsconfig.json options (baseUrl, downlevelIteration, classic), omit .ts/.js extensions under nodenext, or write custom AST build scripts importing typescript's legacy JavaScript Compiler API (Strada), unaware that TypeScript 7.0 runs as a native Go binary whose programmatic API was deferred past 7.0.

### **5\. Async Event-Loop Pathologies: Floating Promises,** forEach**, & Waterfalls**

Because JavaScript Promises begin executing **eagerly upon creation** rather than lazily when awaited, agents make subtle concurrency errors that tsc alone never flags:

* **Floating Promises & Unhandled Rejections:** Forgetting await before an async call (auditLog.write(event)) discards the returned Promise without compile errors unless a type-aware linter checks voided promises—causing background failures to terminate Node processes with UnhandledPromiseRejection.  
* Array.prototype.forEach(async ...) **Hazards:** Agents regularly pass async callbacks into .forEach(). Because .forEach ignores return values and synchronously fires every iteration at once, callers move on before any async work finishes, transactions commit prematurely, and errors vanish into the void.  
* **Sequential** await **Waterfalls & Uncanceled Leaks:** Conversely, inside for (const id of ids) loops, agents await fetchItem(id) sequentially instead of batching independent requests with bounded concurrency and propagating AbortSignal cancellation on timeout or client disconnect.

### **6\. V8 Mechanical Blindness: Hidden-Class Polymorphism & $O({n}^{2})$ Spreads**

Because types evaporate before execution, agents routinely write code that passes tsc while defeating V8 and JavaScriptCore JIT optimizations:

* **Megamorphic Object Shapes:** Agents build objects incrementally (const out: Partial\<Row\> \= {}; if (a) out.a \= a; if (b) out.b \= b;) or invoke delete obj.temp. Varying property insertion orders fracture V8 Hidden Classes (Maps), degrading single-instruction inline-cached property reads into slow megamorphic dictionary lookups.  
* **Quadratic Immutable Copy Churn:** Influenced by functional React reducers, agents write items.reduce((acc, x) \=\> ({ ...acc, \[x.id\]: x }), {}) or \[...acc, next\] across 50,000-element arrays—copying the entire accumulator on every iteration ($O({n}^{2})$ allocations) and saturating the garbage collector's nursery generation.

### **7\. Widening Traps & Closure Narrowing Resets**

Agents struggle with the interplay between TypeScript's literal widening rules and control-flow analysis (CFA):

* **Premature Type Annotations Destroying Narrow Inference:** Writing const routes: Record\<string, RouteConfig\> \= { home: ..., login: ... } widens keys to string, erasing compile-time autocompletion and typo checking on routes.hom—where satisfies Record\<string, RouteConfig\> validates conformance while keeping the exact literal keys.  
* **Lost Narrowing Across Closures:** When a mutable variable (let token: string \| null) is checked with if (\!token) return;, TypeScript narrows token to string in the immediate scope—but resets it back to string \| null inside nested callbacks or closures because token could theoretically be reassigned before the callback fires. Rather than binding const validToken \= token; once, agents spray token\! inside every inner closure.

### **8\. Barrel-File (**index.ts**) Graph Pollution & Circular Live-Binding Crashes**

Agents reflexively create index.ts barrel files (export \* from "./serviceA"; export \* from "./serviceB";) in every folder to tidy import paths. In practice, importing one tiny helper from a barrel forces bundlers, test runners (vitest, node \--test), and serverless cold starts to parse and evaluate hundreds of unrelated modules, defeats tree-shaking whenever transitive dependencies contain top-level side effects, and triggers circular ESM Temporal Dead Zone (ReferenceError: Cannot access '...' before initialization) crashes at startup.

## **Part II: The POIRE Principles of Masterful TypeScript**

The **POIRE** standard aligns TypeScript's static type system with modern ECMAScript runtimes, V8 hidden-class mechanics, and native Go-powered tsc 7.0 builds.

| Pillar | Core Engineering Dimension | Primary TypeScript Idioms & Mechanisms | Agent Anti-Pattern Eliminated |
| :---- | :---- | :---- | :---- |
| **P — Performant** | V8 shape stability, linear memory complexity, and non-blocking I/O | Monomorphic object literals, ES2025 lazy Iterator helpers, TypedArrays, bounded Promise pools \+ AbortSignal | Megamorphic dynamic keys, $O({n}^{2})$ .reduce spreads, sequential await waterfalls |
| **O — Optimal** | Zero-emit erasable footprint, parallelized check graphs, and lean bundles | erasableSyntaxOnly \+ verbatimModuleSyntax, isolatedDeclarations, explicit types: \[...\], \#/\* subpath exports | Runtime enums, missing import type, index.ts barrels, bloated .d.ts inference |
| **I — Idiomatic** | Structural fluency, exact literal preservation, and modern ES2025+ APIs | Discriminated unions \+ assertNever, satisfies, NoInfer\<T\>, Promise.try & Set ops, using / await using | Optional-flag soup, premature type widening, manual try/finally resource leaks |
| **R — Refined** | Perimeter schema parsing, nominal branding, and closed soundness gaps | Standard Schema (Zod/Valibot) over unknown, phantom unique symbol brands, noUncheckedIndexedAccess, readonly | Unvalidated as T JSON casts, swapped string IDs, unchecked arr\[0\] crashes |
| **E — Elegant** | Pure data-first modules, transparent type aliases, and guard-clause clarity | Plain readonly data \+ functions, readable intermediate types, custom x is T predicates, left-aligned narrowing | Enterprise DI decorator classes, 50-line recursive conditional types, nested if trees |

### **P — Performant: V8 Mechanical Sympathy, Linear Pipelines, & Structured Async**

High-performance TypeScript respects the JIT compiler and event loop underneath the erased types:

1. **Construct Monomorphic Object Shapes:** Always initialize every field of a hot data structure unconditionally in the exact same property order—setting absent fields to undefined or null ({ id, score, tag: tag ?? undefined }) rather than conditionally attaching keys or calling delete. Monomorphic shapes allow V8 to share a single Hidden Class (Map) and compile property accesses into fixed-offset pointer loads.  
2. **Use Local Mutation & Lazy ES2025 Iterator Pipelines Over Spread Churn:** Keep function signatures immutable (readonly T\[\] in, fresh U\[\] out) while mutating a pre-allocated local array or Map inside the function body instead of spreading \[...acc, item\] on every step. When chaining transformations or taking slices from large Sets, Maps, or generators, use standardized ES2025 synchronous iterator helpers (map.values().filter(...).map(...).take(limit).toArray())—built into TypeScript 6.0+ es2025 libs—to fuse passes with zero intermediate array allocations.  
3. **Bound Async Concurrency & Propagate** AbortSignal**:** Never fire unbounded Promise.all(tenThousandUrls.map(...)) or sequential for...await waterfalls on independent tasks. Group work through a fixed concurrency limiter, accept { signal?: AbortSignal } in every I/O function, and compose deadlines cleanly with AbortSignal.any(\[callerSignal, AbortSignal.timeout(5\_000)\]).

TypeScript

```

export interface MetricSample {
  readonly tenantId: string;
  readonly latencyMs: number;
  readonly errorCode: string | undefined; // Explicit undefined preserves a single V8 Hidden Class
}

export interface NormalizedBatch {
  readonly accepted: readonly MetricSample[];
  readonly droppedCount: number;
}

/**
 * POIRE PATTERN (Performant):
 * - Lazy ES2025 Iterator pipeline avoids intermediate filtered/mapped arrays
 * - Monomorphic object literal shape on every MetricSample
 * - Linear O(n) single-pass collection with zero object/array spread churn
 */
export function normalizeTopAnomalies(
  rawStream: Iterable<{ tenant?: string; ms: number; err?: string }>,
  thresholdMs: number,
  limit: number,
): NormalizedBatch {
  let droppedCount = 0;

  const accepted = Iterator.from(rawStream)
    .filter((entry) => {
      if (!entry.tenant || !Number.isFinite(entry.ms)) {
        droppedCount += 1;
        return false;
      }
      return entry.ms >= thresholdMs;
    })
    .map(
      (entry): MetricSample => ({
        tenantId: entry.tenant as string, // Safe: narrowed directly in preceding filter
        latencyMs: entry.ms,
        errorCode: entry.err ?? undefined,
      }),
    )
    .take(limit)
    .toArray();

  return { accepted, droppedCount };
}

```

### **O — Optimal: Erasable Zero-Emit Syntax, Parallel Check Graphs, & Lean Bundles**

Where *Performant* governs runtime execution speed, *Optimal* governs **transpile elimination, compilation graph parallelism, and shipped byte size**:

1. **Stay Strictly Inside the Erasable Subset (**erasableSyntaxOnly**):** Treat TypeScript solely as a static verification layer over standard JavaScript. Enable erasableSyntaxOnly and verbatimModuleSyntax: replace enum declarations with as const frozen objects plus a derived union type, replace parameter properties with explicit \#private or readonly class fields, and mark all type-only imports with import type. Your .ts source files then run directly on Node 24/26 without a build step, loader, or source-map translation lag.  
2. **Unlock Parallel Monorepo Builds with** isolatedDeclarations**:** In multi-package workspaces, enable isolatedDeclarations: true so exported functions, constants, and classes carry explicit, self-contained type annotations. Because .d.ts files can then be emitted syntactically per file without invoking cross-module type inference, TypeScript 7.0's parallel project-reference builder decouples downstream type-checking from upstream check completion.  
3. **Prune Ambient** @types **& Eliminate Barrels:** Explicitly declare "types": \["node"\] (or \[\] in browser packages) to leverage TypeScript 6.0/7.0's lean global scanning, cutting unnecessary node\_modules/@types resolution overhead by 20–50%. Replace internal index.ts barrels with Node \#/\* package.json subpath imports ("\#/auth/\*": "./src/auth/\*.ts") and "sideEffects": false so bundlers load and ship only the exact leaf modules imported.

TypeScript

```

// ANTI-PATTERN: Non-erasable runtime enum throws ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX on native Node
// export enum JobStatus { Queued = "queued", Running = "running", Failed = "failed" }

// POIRE PATTERN (Optimal): 100% erasable, tree-shakeable, isolatedDeclarations-compliant enum idiom
export const JobStatus = {
  Queued: "queued",
  Running: "running",
  Succeeded: "succeeded",
  Failed: "failed",
} as const;

export type JobStatus = (typeof JobStatus)[keyof typeof JobStatus];

```

### **I — Idiomatic: Discriminated Unions, Exact Inference, & Deterministic Lifecycles**

Idiomatic TypeScript works *with* structural control-flow analysis rather than fighting it:

1. **Make Impossible States Unrepresentable via Discriminated Unions:** Never model mutually exclusive states with bags of optional fields ({ isLoading: boolean; data?: Payload; error?: Error }), which permit nonsensical combinations like { isLoading: true, error: new Error() }. Model every state transition as a tagged union keyed on a shared literal discriminant (status or kind) and enforce compile-time exhaustiveness at switch boundaries with assertNever.  
2. **Validate Without Widening via** satisfies **& Pin Inference via** NoInfer\<T\>**:** Use satisfies on lookup tables, route definitions, and design tokens so TypeScript verifies structural conformance while retaining exact literal keys and tuple arities. In generic APIs where one parameter defines T and another merely consumes T, wrap the consumer in built-in NoInfer\<T\> so invalid arguments report a clean mismatch at the offending argument rather than widening T into an unintended union.  
3. **Manage Lifecycles Deterministically with** using **/** await using **&** Promise.try**:** Wrap file handles, database transactions, test servers, distributed locks, and OpenTelemetry spans in ECMAScript Explicit Resource Management (Symbol.dispose and Symbol.asyncDispose), guaranteeing deterministic reverse-order teardown even when exceptions unwind the stack. Start promise chains that invoke potentially synchronous-throwing callbacks with Promise.try(() \=\> ...) rather than verbose new Promise((resolve) \=\> resolve(fn())) wrappers.

TypeScript

```

export type PaymentOutcome =
  | { readonly kind: "settled"; readonly receiptId: string; readonly settledAtIso: string }
  | { readonly kind: "declined"; readonly reason: "insufficient_funds" | "card_expired"; readonly retryable: boolean }
  | { readonly kind: "pending_3ds"; readonly challengeUrl: string };

function assertNever(unhandled: never): never {
  throw new Error(`Unhandled discriminated union member: ${JSON.stringify(unhandled)}`);
}

export function describeOutcome(outcome: PaymentOutcome): string {
  switch (outcome.kind) {
    case "settled":
      return `Paid (${outcome.receiptId})`;
    case "declined":
      return `Declined: ${outcome.reason}`;
    case "pending_3ds":
      return `Action required at ${outcome.challengeUrl}`;
    default:
      // Adding a 4th variant to PaymentOutcome causes an immediate compile error right here
      return assertNever(outcome);
  }
}

// `satisfies` checks values against Record<PaymentOutcome["kind"], number> WITHOUT widening keys to `string`
export const RETRY_BACKOFF_MS = {
  settled: 0,
  declined: 5_000,
  pending_3ds: 1_000,
} as const satisfies Record<PaymentOutcome["kind"], number>;

```

### **R — Refined: Perimeter Schema Parsing, Nominal Branding, & Total Soundness**

Refined TypeScript bridges the runtime erasure gap by pairing strict boundary verification with zero-cost nominal types:

1. **Parse, Don't Cast (**unknown **Perimeter \+ Standard Schema):** Treat every external boundary—HTTP bodies, webhook payloads, URL search params, localStorage, message queues, environment variables, and catch (err: unknown) blocks—as unknown. Parse inputs once at the edge using a Standard Schema validator (Zod, Valibot, or ArkType) and derive your static domain types directly from the schema (type WebhookEvent \= z.infer\<typeof WebhookEventSchema\>) so runtime validation and compile-time types never drift apart.  
2. **Enforce Nominal Domain Invariants with Phantom Brands:** Prevent primitive obsession—such as passing an OrgId into a parameter expecting UserId, or interpolating raw user text where SanitizedHtml is required—by intersecting primitives with an uninstantiated unique symbol property. The brand exists solely in the type checker with **zero** runtime wrapper allocation.  
3. **Seal** tsconfig **Soundness Holes & Default to Immutability:** Enable noUncheckedIndexedAccess: true (forcing safe narrowing on arr\[i\] and map\[k\]), exactOptionalPropertyTypes: true (distinguishing { key?: string } missing keys from explicit undefined), and noPropertyAccessFromIndexSignature: true. Mark interfaces readonly and accept readonly T\[\] / ReadonlyMap\<K, V\> parameters by default so functions document non-mutation at the type level.

TypeScript

```

declare const TenantIdBrand: unique symbol;
declare const UserIdBrand: unique symbol;

export type TenantId = string & { readonly [TenantIdBrand]: never };
export type UserId = string & { readonly [UserIdBrand]: never };

export function parseTenantId(raw: unknown): TenantId {
  if (typeof raw !== "string" || !/^tnt_[a-z0-9]{16}$/.test(raw)) {
    throw new TypeError("Invalid TenantId format");
  }
  return raw as TenantId; // Narrow, single-line smart-constructor boundary
}

export interface PooledLease extends AsyncDisposable {
  readonly connectionId: string;
  query(sql: string, params: readonly unknown[]): Promise<readonly unknown[]>;
}

/**
 * POIRE PATTERN (Refined):
 * - Nominal TenantId & UserId cannot be transposed at call sites
 * - `await using` guarantees lease release on return, throw, or cancellation
 */
export async function fetchMemberRoles(
  acquireLease: () => Promise<PooledLease>,
  tenantId: TenantId,
  userId: UserId,
): Promise<readonly string[]> {
  await using lease = await acquireLease();
  const rows = await lease.query(
    "SELECT role FROM memberships WHERE tenant_id = $1 AND user_id = $2",
    [tenantId, userId],
  );
  return rows.filter((r): r is string => typeof r === "string");
}

```

### **E — Elegant: Data-First Modules, Transparent Types, & Left-Aligned Narrowing**

Elegance in TypeScript means stripping away both transplanted OOP ceremony and inscrutable type-level wizardry until only clear domain logic remains:

1. **Plain** readonly **Data \+ Pure Functions Over Class Hierarchies:** Express business logic as pure functions exported from cohesive ESM modules operating on plain readonly interfaces and discriminated unions. Reserve class strictly for stateful protocol clients, Error subclasses chaining { cause }, and Disposable resource handles—avoiding decorator-driven DI containers that obscure control flow and break native erasable execution.  
2. **Optimize Types for Human & Agent Comprehension:** Prefer explicit, named intermediate helper types over deeply nested conditional one-liners. A public signature whose hover preview shows Result\<OrderSummary, OrderValidationError\> is vastly superior to an inferred 40-line mapped conditional expression.  
3. **Narrow Early at the Left Margin:** Place type guards, schema parses, and custom type predicates (function isFulfilled\<T\>(r: PromiseSettledResult\<T\>): r is PromiseFulfilledResult\<T\>) at the top of scopes with early returns. Once past the guard line, every variable carries its exact narrowed domain type with zero inline casts or optional-chaining noise (user?.profile?.address?.zip ?? "").

## **Part III: Operationalizing POIRE for Coding Agents**

Because tsc alone permits as unknown as T, floating promises, and runtime shape deoptimizations, high-reliability TypeScript agent setups combine a locked-down TypeScript 6.0/7.0 configuration with fast type-aware lint gates and explicit AGENTS.md triggers:

1. **Harden** tsconfig.json **for TS 6.0 / 7.0 & Erasable Execution:** Turn unsound escape hatches and non-erasable legacy features into immediate compiler errors:  
2. JSON

```

{
  "compilerOptions": {
    "target": "es2025",
    "lib": ["es2025"],
    "module": "nodenext",
    "moduleResolution": "nodenext",
    "rootDir": "./src",
    "types": ["node"],
    "noEmit": true,

    "strict": true,
    "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true,
    "noImplicitOverride": true,
    "noPropertyAccessFromIndexSignature": true,
    "noFallthroughCasesInSwitch": true,
    "noUncheckedSideEffectImports": true,

    "erasableSyntaxOnly": true,
    "verbatimModuleSyntax": true,
    "rewriteRelativeImportExtensions": true,
    "isolatedDeclarations": true
  },
  "include": ["src/**/*.ts"]
}

```

5.   
6. **Block Type Laundering & Async Hazards via Type-Aware Linting:** Pair fast AST linters (oxlint or Biome) with type-checked rules (typescript-eslint v8+ strictTypeChecked or Biome's type-informed rules) to forbid the exact shortcuts agents abuse when stuck:  
   * @typescript-eslint/no-explicit-any & no-unsafe-type-assertion: Bans any and unsafe narrowing as casts outside dedicated smart constructors.  
   * @typescript-eslint/no-floating-promises & no-misused-promises: Catches unawaited Promise calls and async callbacks passed to .forEach() or event emitters.  
   * @typescript-eslint/switch-exhaustiveness-check: Enforces exhaustive handling across every union switch.  
   * @typescript-eslint/consistent-type-imports & no-non-null-assertion: Enforces import type and bans \! postfix assertions.  
   * @typescript-eslint/ban-ts-comment: Forbids @ts-ignore, permitting @ts-expect-error only with a mandatory justification string exceeding 15 characters.  
7. **Exploit Native Go** tsc **7.0 Speed in Inner Agent Loops:** With TypeScript 7.0's native Go compiler shrinking multi-minute monorepo checks down to seconds, require agents to run npx tsc \--build \--noEmit \--pretty false (disabling multi-line ANSI code frames to conserve context tokens) alongside targeted native test runs (node \--test src/module.test.ts or vitest run src/module.test.ts) after every logical change. If legacy codegen plugins still require the pre-7.0 JavaScript Compiler API, keep @typescript/typescript6 aliased solely for that build step while running 7.0 tsc for all interactive agent verification.  
8. **Define Explicit Refactor Triggers in** AGENTS.md**:** Instruct the agent to pause and refactor its data boundary whenever it is tempted to write as unknown as, add \! to silence undefined, introduce an enum or index.ts barrel, write JSON.parse(...) as T without a schema validator, or spread an accumulator inside .reduce().

