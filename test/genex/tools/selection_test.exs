defmodule Genex.Tools.SelectionTest do
  use ExUnit.Case, async: true
  alias Genex.Tools.Selection
  alias Genex.Types.Chromosome

  @moduledoc """
  SELECTION — choosing parents (and survivors) by fitness.

  Selection is the evolutionary pressure of a GA. Without it, the population
  drifts randomly; with too much of it, the population converges prematurely
  on a local optimum and loses diversity.

      strategy        pressure   diversity preserved?
      ──────────────  ─────────  ────────────────────
      natural (elite) very high  no — top N only
      worst           inverted   debugging / niche use
      random          none       maximum
      tournament      tunable    yes (k controls pressure)
      roulette        proportional, biased toward fit individuals
      SUS             roulette without bias from RNG clumping

  Genex assumes the population is **already sorted** by fitness when
  `natural` / `worst` are called — they are simple `take` / `take_reverse`.
  """

  # Fixture: 10 chromosomes with fitness 1..10 already sorted descending.
  defp pop do
    for f <- 10..1//-1 do
      %Chromosome{genes: [f], fitness: f, f: & &1.fitness, collection: & &1}
    end
  end

  describe "natural/2 — pure elitism" do
    test "selects the top-N (assumes population is pre-sorted desc)" do
      [c1, c2, c3] = Selection.natural(pop(), 3)
      assert c1.fitness == 10
      assert c2.fitness == 9
      assert c3.fitness == 8
    end
  end

  describe "worst/2 — inverse selection" do
    test "selects the bottom-N from a desc-sorted population" do
      result = Selection.worst(pop(), 3)
      assert Enum.map(result, & &1.fitness) == [1, 2, 3]
    end
  end

  describe "random/2 — no selection pressure" do
    test "returns N members drawn uniformly without replacement" do
      result = Selection.random(pop(), 4)
      assert length(result) == 4
      # all distinct (no replacement)
      assert length(Enum.uniq(result)) == 4
    end
  end

  describe "tournament/3 — knob-controlled pressure" do
    # Tournament size k = strength of selection.
    # k=1 ⇒ random selection. k=N ⇒ deterministic elitism.
    # In practice 2..5 gives a useful balance for most problems.
    test "k = population_size always yields the global best" do
      pool = pop()
      [winner] = Selection.tournament(pool, 1, length(pool))
      assert winner.fitness == 10
    end

    test "selects the requested number of winners" do
      assert length(Selection.tournament(pop(), 5, 3)) == 5
    end
  end

  describe "roulette/2 — fitness-proportional selection" do
    test "every result is a member of the input population" do
      pool = pop()
      results = Selection.roulette(pool, 20)
      assert length(results) == 20
      for r <- results, do: assert(r in pool)
    end
  end
end
