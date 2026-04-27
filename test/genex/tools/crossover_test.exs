defmodule Genex.Tools.CrossoverTest do
  use ExUnit.Case, async: true
  alias Genex.Tools.Crossover
  alias Genex.Types.Chromosome

  @moduledoc """
  CROSSOVER — recombining two parents into two children.

  Crossover is the *exploitation* operator: it combines existing good
  building-blocks rather than inventing new ones (that's mutation's job).

  Two invariants every binary-friendly crossover must preserve:

    1. **Chromosome length** — children must be the same size as parents.
       (Otherwise downstream operators break and your fitness function
       starts seeing malformed inputs.)
    2. **Gene pool conservation** — every gene in a child comes from
       *some* parent at the same locus. No new alleles are introduced.

  These tests verify those invariants without caring about which parent
  contributed which gene (that's stochastic).
  """

  defp chromo(genes) do
    %Chromosome{
      genes: genes,
      size: length(genes),
      f: & &1.fitness,
      collection: & &1
    }
  end

  describe "single_point/2 — classic 1-cut recombination" do
    test "preserves chromosome length" do
      p1 = chromo(Enum.to_list(1..10))
      p2 = chromo(Enum.to_list(11..20))
      {c1, c2} = Crossover.single_point(p1, p2)
      assert c1.size == 10
      assert c2.size == 10
    end

    test "every gene in a child came from the matching parent's pool" do
      p1 = chromo(List.duplicate(:a, 6))
      p2 = chromo(List.duplicate(:b, 6))
      {c1, c2} = Crossover.single_point(p1, p2)
      # Together the children must contain exactly 6 :a and 6 :b — the union.
      union = c1.genes ++ c2.genes
      assert Enum.count(union, &(&1 == :a)) == 6
      assert Enum.count(union, &(&1 == :b)) == 6
    end
  end

  describe "two_point/2 — two cuts, middle slice swapped" do
    test "preserves length and total gene pool" do
      p1 = chromo(Enum.to_list(1..8))
      p2 = chromo(Enum.to_list(101..108))
      {c1, c2} = Crossover.two_point(p1, p2)
      assert c1.size == 8 and c2.size == 8
      assert Enum.sort(c1.genes ++ c2.genes) ==
               Enum.sort(p1.genes ++ p2.genes)
    end
  end

  describe "uniform/3 — gene-by-gene coin flip" do
    # NOTE — Genex's `probability` argument here is the chance of *keeping*
    # each locus (not swapping it), which is the inverse of the convention
    # most GA textbooks use. These tests pin down the actual library
    # behavior so future changes don't silently flip semantics.
    #
    #   probability = 1.0 → never swap → children == parents
    #   probability = 0.0 → always swap → children are mirrored parents
    test "probability=1.0 keeps every gene (children == parents)" do
      p1 = chromo([1, 2, 3, 4])
      p2 = chromo([5, 6, 7, 8])
      {c1, c2} = Crossover.uniform(p1, p2, 1.0)
      assert c1.genes == p1.genes
      assert c2.genes == p2.genes
    end

    test "probability=0.0 swaps every gene (children == mirrored parents)" do
      p1 = chromo([1, 2, 3, 4])
      p2 = chromo([5, 6, 7, 8])
      {c1, c2} = Crossover.uniform(p1, p2, 0.0)
      assert c1.genes == p2.genes
      assert c2.genes == p1.genes
    end
  end
end
