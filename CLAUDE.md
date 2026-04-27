# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Genex is an Elixir library for writing evolutionary / genetic algorithms, inspired by Python's DEAP. Library code only — no application; users embed it via `use Genex` in their own modules. Currently `1.0.1-beta`, requires `elixir ~> 1.9`.

## Commands

- `mix deps.get` — install deps
- `mix test` — run all tests
- `mix test test/genex/evolution_test.exs` — single test file
- `mix test test/genex/evolution_test.exs:42` — single test at line 42
- `mix coveralls` / `mix coveralls.html` — coverage (ExCoveralls)
- `mix credo` — linter
- `mix run examples/one_max.exs` — run an example problem (also `knapsack`, `tsp`, `speller`, `n_queens`, `interactive`)
- `iex -S mix` then `MyProblem.run()` — interactive usage

Note `mix.exs` adds `test/support` to compile paths only in `:test` env.

## Architecture

Three-phase mental model used throughout the docstrings:
1. **Problem definition** — user module does `use Genex` and implements callbacks `genotype/0`, `fitness_function/1`, `terminate?/1` (+ optional `collection/0`, `weights/0`, `datatype/0`).
2. **Evolution definition** — choice of evolution strategy module (`Simple`, `MuPlusLambda`, `MuCommaLambda`, `Coevolution`).
3. **Execution** — `run/1` is injected by the `use Genex` macro in `lib/genex.ex`.

### Control flow (`lib/genex.ex` → `lib/genex/evolution/*.ex`)

`use Genex` injects `run/1` which:
1. `seed/1` builds an initial `%Population{chromosomes: [%Chromosome{...}]}` by streaming `genotype/0` `population_size` times, wrapping each gene set in a `Chromosome` with refs to `fitness_function/1` and `collection/0`.
2. Dispatches to `evolution.init → evaluation → evolve(... &terminate?/1) → termination`. The `evolution` module is selected via `:evolution` opt (default `Genex.Evolution.Simple`).

Each evolution module does `use Genex.Evolution`, which is itself a behaviour (`lib/genex/evolution.ex`) defining the per-generation pipeline:
`init → evaluation → selection → variation (crossover/mutation/migration) → reinsertion → transition → termination`.
Default implementations live inside the `__using__` macro of `Genex.Evolution`; concrete evolution modules (e.g. `Simple`) override only what they need.

### Module groups (see `mix.exs:groups_for_modules` for the canonical list)

- `Genex.Types.{Chromosome, Population, Community}` — core data structures. Chromosomes carry `genes`, `size`, `weights`, function refs `f` (fitness) and `collection`.
- `Genex.Tools.{Selection, Crossover, Mutation, Migration}` — pluggable genetic operators. Selected via opts like `:selection_type`, `:crossover_type`, `:mutation_type` which are functions, not atoms.
- `Genex.Tools.Genotype` — helpers (`binary/1`, `permutation/1`, …) that produce gene sequences for `genotype/0`.
- `Genex.Tools.Evaluation` (+ `Indicator`, `Penalty`) — multi-objective utilities and constraint penalties. Multi-objective is supported by returning an enum from `fitness_function/1` and matching `weights/0` (use `-1` to minimize).
- `Genex.Tools.Benchmarks.{Binary, SingleObjectiveContinuous, MultiObjectiveContinuous, SymbolicRegression}` — standard test problems including Chuang multi-objective functions (recently added per `git log`).
- `Genex.Support.{Genealogy, HallOfFame, Logbook, Checkpoint}` — observability/persistence side-channels updated during evolution. Genealogy uses `libgraph`; logbook uses `table_rex` (only runtime dep); statistics via `:statistics`.
- `Genex.Visualizer` (+ `Visualizer.Text`) — pluggable text/UI output, selected via `:visualizer` opt.
- `Genex.Engine.Cuda` — exists but is exploratory; do not assume it is wired into the default pipeline.

### Chromosome repair / `collection`

The `collection/0` callback returns a function `Enum.t -> Enum.t`. After each generation chromosomes are "repaired" by re-applying `collection` because many `Enum.*` operators flatten structures back to lists. Override this when using `MapSet`, custom structs, etc. Default is `& &1`.

### Configuration

Run options (passed as Keyword list to `run/1`) include `:population_size`, `:selection_type`, `:crossover_type`, `:mutation_type`, `:survival_selection_type`, `:selection_rate`, `:mutation_rate`, `:survival_rate`, `:evolution`, `:visualizer`. Operator opts take **functions**, e.g. `selection_type: &Selection.tournament(&1, 4, &2)`. See `guides/introduction/configuration.md`.

## Docs

User-facing guides live in `guides/{introduction,operators,evolutions,support,tutorials}/*.md` and are wired into ExDoc via `mix.exs`. Update these alongside code changes that touch operator semantics or callback contracts.
