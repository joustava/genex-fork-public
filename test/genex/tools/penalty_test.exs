defmodule Genex.Tools.Evaluation.PenaltyTest do
  use ExUnit.Case, async: true
  alias Genex.Tools.Evaluation.Penalty
  alias Genex.Types.Chromosome

  @moduledoc """
  PENALTY FUNCTIONS — handling **constrained** optimization problems.

  Many real problems aren't "maximize X" — they're "maximize X subject to
  some constraint Y ≤ Y_max." Knapsack is the canonical example: maximize
  total profit, but the items must fit in the bag.

  Three common ways to handle constraints in a GA:

    1. **Repair**       — fix infeasible chromosomes after variation.
    2. **Filter**       — reject infeasible chromosomes (wasteful).
    3. **Penalize**     — let infeasibles exist but punish their fitness.
                          ↑ this module's strategy

  Penalty pushes infeasible solutions toward valid ones via fitness
  pressure rather than hard rejection. They still contribute genetic
  material to crossover.
  """

  defp chromo(genes, fitness \\ 100) do
    %Chromosome{
      genes: genes,
      size: length(genes),
      fitness: fitness,
      f: & &1.fitness,
      collection: & &1
    }
  end

  describe "delta/4 — fixed penalty for infeasibility" do
    test "feasible chromosomes pass through unchanged" do
      c = chromo([1, 1, 1], 42)
      always_valid = fn _ -> true end
      assert Penalty.delta(c, always_valid, -1000) == c
    end

    test "infeasible chromosomes get fitness replaced with the penalty" do
      c = chromo([1, 1, 1], 42)
      always_invalid = fn _ -> false end
      penalized = Penalty.delta(c, always_invalid, 0)
      # delta starts as the penalty (0) and accumulates -distance per gene.
      # Default distance is fn _ -> 0 end, so penalty stays at 0.
      assert penalized.fitness == 0
      assert penalized.fitness < c.fitness
    end

    test "distance function adds gradient toward feasibility" do
      # A custom distance lets the GA see *how badly* a constraint is violated,
      # so it can climb back toward feasibility instead of falling off a cliff.
      c = chromo([1, 1, 1], 100)
      invalid = fn _ -> false end
      distance = fn gene -> gene * 5 end
      # delta=0, then -5 per gene -> 0 - 5 - 5 - 5 = -15
      assert Penalty.delta(c, invalid, 0, distance).fitness == -15
    end

    test "is composable — Penalty.delta returns a chromosome you can pipe" do
      c = chromo([0], 50)
      valid = fn _ -> true end

      result =
        c
        |> Penalty.delta(valid, -10)
        |> Penalty.delta(valid, -20)

      assert result.fitness == 50
    end
  end
end
