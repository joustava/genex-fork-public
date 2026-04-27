defmodule Genex.Tools.GenotypeTest do
  use ExUnit.Case, async: true
  alias Genex.Tools.Genotype

  @moduledoc """
  GENOTYPE — how a candidate solution is **encoded**.

  Every GA starts by deciding what a "solution" looks like as a sequence of
  genes. The genotype is the search-space representation; it constrains which
  crossover / mutation operators are even meaningful.

      problem            typical genotype
      ─────────────────  ───────────────────────────────────
      One-Max            binary       [0, 1, 1, 0, ...]
      Knapsack           binary       (one bit per item)
      Speller            bitstring    ["h", "e", "l", ...]
      TSP / N-Queens     permutation  [3, 1, 4, 1, 5, ...]
      Continuous opt.    distribution (normal, uniform, ...)

  The helpers in `Genex.Tools.Genotype` produce a *single random gene set*.
  `Genex` then calls them N times to build the initial population.
  """

  describe "binary/1 — bit-string encoding for One-Max / Knapsack" do
    test "produces a list of the requested size" do
      assert length(Genotype.binary(20)) == 20
    end

    test "every gene is either 0 or 1" do
      for gene <- Genotype.binary(50), do: assert(gene in [0, 1])
    end
  end

  describe "permutation/1 — order-based encoding for TSP / N-Queens" do
    # KEY PROPERTY: a permutation contains every value exactly once.
    # This is why TSP needs special crossover operators (PMX, OX) —
    # naive single-point crossover would produce duplicate cities.
    test "from a list: same multiset, possibly different order" do
      values = Enum.to_list(1..10)
      perm = Genotype.permutation(values)
      assert Enum.sort(perm) == values
    end

    test "from a range: every integer appears exactly once" do
      perm = Genotype.permutation(1..20)
      assert Enum.sort(perm) == Enum.to_list(1..20)
    end

    test "non-enumerable input raises" do
      assert_raise RuntimeError, fn -> Genotype.permutation(:not_enum) end
    end
  end

  describe "bitstring/2 — character encoding for Speller / symbolic problems" do
    test ":downcase alphabet contains only a-z" do
      genes = Genotype.bitstring(100, :downcase)
      assert length(genes) == 100
      for g <- genes, do: assert(g =~ ~r/^[a-z]$/)
    end

    test ":alphanumeric mixes letters and digits" do
      genes = Genotype.bitstring(200, :alphanumeric)
      assert Enum.any?(genes, &(&1 =~ ~r/[0-9]/))
      assert Enum.any?(genes, &(&1 =~ ~r/[a-z]/))
    end
  end
end
