# POIRE-TOPS

*Describe healthy code with POIRE. Enforce it with TOPS.*

POIRE (*pwahr*) names what healthy code looks like in a language, and the conditions that make it sick, most of all code an agent wrote. TOPS, the Testing and Optimization Protocol Suite, proves which conditions are present, forecasts where the next ones will form, and refuses a merge that carries them. This repository is the hub for both halves: the frame, the language documents, and links to every TOPS kit.

The letters stand for Performant, Optimal, Idiomatic, Refined and Elegant. The name was chosen because it is a word, *poire*, French for pear. It is a mnemonic, not a ranking.

## Read first

- [POIRE-TOPS](POIRE-TOPS.md): the frame. Five pillars, each failing by deficiency or excess; harmony in place of maximum; the four acts of health (preventive, diagnostic, prognostic, curative) across the lifecycle (before, during, after the code is written); the condition record; the binding rules.
- [The 2026-11-27 assessment](assessments/2026-11-27-poire-tops.md): the first sketches weighed against TOPS canon, with every defect in their examples listed.

## The series

| Language | POIRE document | TOPS kit | Checked exemplars |
|---|---|---|---|
| Rust | [Rust-POIRE 0.2](rust/RUST-POIRE.md) | [Hedronite/rust-tops](https://github.com/Hedronite/rust-tops) | [`rust/exemplars/`](rust/exemplars), gated by Rust-TOPS from [`rust.yml`](.github/workflows/rust.yml) |
| Go | [Go-POIRE 0.2](go/GO-POIRE.md) | [Hedronite/go-tops](https://github.com/Hedronite/go-tops) | [`go/exemplars/`](go/exemplars), gated by Go-TOPS from [`go.yml`](.github/workflows/go.yml) |
| TypeScript | [TS-POIRE 0.2](ts/TS-POIRE.md) | [Hedronite/web-tops](https://github.com/Hedronite/web-tops) | [`ts/exemplars/`](ts/exemplars), gated by Web-TOPS from [`ts.yml`](.github/workflows/ts.yml) |
| Gleam | [Gleam-POIRE 0.2](gleam/GLEAM-POIRE.md) | none yet: a Gleam-TOPS waits for Gleam code to gate | [`gleam/core`](gleam/core), [`gleam/otp`](gleam/otp), [`gleam/fixtures`](gleam/fixtures), gated by [`gleam.yml`](.github/workflows/gleam.yml) alone |

Every 0.2 document has the same shape: diagnosis, prognosis, cure, then prevention and enforcement. Every code block in one is an excerpt from the exemplars beside it in this repository, which pass their kit's gate on every change. The kit stays the gate and the owner of the configuration: each workflow installs or checks out its kit at a pinned commit. Each counter-example a lint can see is held to that lint, so the build fails if the detector stops firing.

## Layout

```text
POIRE-TOPS.md          the frame
assessments/           dated assessments
rust/                  Rust-POIRE, and its exemplar crate in exemplars/
go/                    Go-POIRE, and its exemplar module in exemplars/
ts/                    TS-POIRE, and its exemplar package in exemplars/
gleam/                 Gleam-POIRE, its exemplars in core/ and otp/, its counter-examples in fixtures/
.github/workflows/     one gate per language
drafts/0.1.0/          the first sketches, kept as filed
```

## Rules this repository keeps

1. Law beats prose. When a POIRE example and a TOPS law disagree, the law wins, and the disagreement becomes a task.
2. Exemplars are code, checked by their kit's gate, from this repository's workflows, before any document cites them. Gleam's, until it has a kit, are checked by the `gleam` workflow alone.
3. A cure carries evidence; a performance claim carries a measurement.
4. Configuration has one owner: the TOPS kit. These documents cite it and never restate it.
