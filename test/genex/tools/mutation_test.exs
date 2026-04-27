defmodule Genex.Tools.MutationTest do
  use ExUnit.Case, async: true
  alias Genex.Tools.Mutation
  alias Genex.Types.Chromosome

  @moduledoc """
  MUTATION — random local perturbation of a single chromosome.

  Mutation is the *exploration* operator. Where crossover only shuffles
  genes that already exist in the population, mutation can re-introduce
  alleles that have been lost (e.g. every individual is now `1` at locus 4 —
  only mutation can put a `0` back there).

  Mutation rate is typically very low (1/N to a few percent). Too high
  and the algorithm becomes a random walk; too low and the search gets
  trapped in local optima once diversity is exhausted.
  """

  defp chromo(genes) do
    %Chromosome{
      genes: genes,
      size: length(genes),
      f: & &1.fitness,
      collection: & &1
    }
  end

  describe "bit_flip/1 — flips every bit (XOR with 1)" do
    test "size and structure are preserved" do
      c = Mutation.bit_flip(chromo([0, 1, 0, 1, 1]))
      assert c.size == 5
    end

    test "every 0 becomes 1 and every 1 becomes 0" do
      c = Mutation.bit_flip(chromo([0, 0, 1, 1, 0, 1]))
      assert c.genes == [1, 1, 0, 0, 1, 0]
    end
  end

  describe "bit_flip/2 — probabilistic per-bit flip" do
    # This is the form used in actual GAs — a per-locus probability `p`.
    # p=0 ⇒ identity, p=1 ⇒ same as bit_flip/1.
    test "p=0.0 leaves the chromosome unchanged" do
      original = [0, 1, 0, 1, 1, 0]
      c = Mutation.bit_flip(chromo(original), 0.0)
      assert c.genes == original
    end

    test "p=1.0 deterministically inverts every bit" do
      c = Mutation.bit_flip(chromo([0, 0, 1, 1]), 1.0)
      assert c.genes == [1, 1, 0, 0]
    end

    test "0 < p < 1 yields valid binary genes of the same length" do
      c = Mutation.bit_flip(chromo(List.duplicate(0, 100)), 0.5)
      assert length(c.genes) == 100
      for g <- c.genes, do: assert(g in [0, 1])
    end
  end
end
