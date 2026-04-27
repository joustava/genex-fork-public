defmodule Genex.EvolutionTest do
  use ExUnit.Case, async: true

  @moduledoc """
  END-TO-END EVOLUTION — the full GA loop exercised on the simplest
  possible problem.

  This is where every operator comes together. The flow injected by
  `use Genex` is:

      seed → init → evaluation → ┌─ select → variation → reinsertion → transition ─┐
                                 │                                                   │
                                 └────────── while not terminate? ────────────────── ┘
                                                       │
                                                       ▼
                                                  termination

  We use **One-Max** (maximize the number of 1s in a binary string) as the
  smoke test. It is to GAs what FizzBuzz is to programming: the smallest
  problem that touches selection, crossover, mutation, and termination.

  These tests are tagged `:slow` — a full evolution is not microsecond-fast.
  Run with `mix test --include slow`, or skip with default `mix test`.
  """

  defmodule OneMax do
    @moduledoc "Maximize the count of 1s in a 20-bit chromosome."
    use Genex
    def genotype, do: Genotype.binary(20)
    def fitness_function(c), do: Enum.sum(c.genes)
    # Stop at the optimum or after 200 generations as a safety net —
    # a runaway test is worse than a flaky one.
    def terminate?(p), do: p.max_fitness == 20 or p.generation >= 200
  end

  @tag :slow
  test "Genex solves One-Max — wires together selection, crossover, mutation, termination" do
    pop = OneMax.run(population_size: 100)
    # We don't assert exact 20 because RNG can occasionally fall short on a
    # short run; 18 is well above the ~10 expected from random sampling.
    assert pop.max_fitness >= 18
    assert pop.size == 100
    assert pop.generation > 0
  end

  @tag :slow
  test "configurable operators — tournament + uniform crossover also converges" do
    # The point isn't speed — it's that every knob is just a function pluggable
    # at runtime, which is the architectural premise of the library.
    pop =
      OneMax.run(
        population_size: 100,
        selection_type: &Genex.Tools.Selection.tournament(&1, &2, 3),
        crossover_type: &Genex.Tools.Crossover.uniform(&1, &2, 0.5)
      )

    assert pop.max_fitness >= 18
  end
end
