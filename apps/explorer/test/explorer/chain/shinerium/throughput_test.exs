# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule Explorer.Chain.Shinerium.ThroughputTest do
  use Explorer.DataCase

  alias Explorer.Chain.Shinerium.Throughput

  # Block times are whole seconds, several blocks to a second; a window is the
  # whole seconds before the newest block's own (block-explorer-plan 11.44).
  @newest ~U[2026-12-13 11:32:11.000000Z]

  defp block_at(number, seconds_before, opts \\ []) do
    insert(:block, Keyword.merge([number: number, timestamp: DateTime.add(@newest, -seconds_before, :second)], opts))
  end

  defp with_transactions(block, count) do
    for _ <- 1..count//1, do: :transaction |> insert() |> with_block(block)
    block
  end

  describe "compute/1" do
    test "the minute's and the ten seconds' transactions, without the newest block's second" do
      block_at(100, 61) |> with_transactions(2)
      block_at(101, 60) |> with_transactions(3)
      block_at(102, 30) |> with_transactions(4)
      block_at(103, 11) |> with_transactions(8)
      block_at(104, 10) |> with_transactions(5)
      block_at(105, 1) |> with_transactions(1)
      block_at(106, 0) |> with_transactions(7)
      # a block off the canonical chain is no block of the window
      block_at(105, 5, consensus: false)

      assert Throughput.compute(@newest) == %{
               block_number: 106,
               block_timestamp: @newest,
               stale: false,
               minute: %{seconds: 60, blocks: 5, transactions: 21, tps: 0.35},
               ten_seconds: %{seconds: 10, blocks: 2, transactions: 6, tps: 0.6}
             }
    end

    test "a window without transactions has its blocks and no rate" do
      block_at(10, 40)
      block_at(11, 20)
      block_at(12, 0) |> with_transactions(3)

      assert %{
               minute: %{blocks: 2, transactions: 0, tps: +0.0},
               ten_seconds: %{blocks: 0, transactions: 0, tps: +0.0}
             } = Throughput.compute(@newest)
    end

    test "the rate is the transactions over the window's seconds, to two decimals" do
      block_at(10, 59) |> with_transactions(1)
      block_at(11, 0)

      assert %{minute: %{transactions: 1, tps: 0.02}} = Throughput.compute(@newest)
    end

    test "a newest block more than five minutes old is stale" do
      block_at(10, 0)

      refute Throughput.compute(DateTime.add(@newest, 300, :second)).stale
      assert Throughput.compute(DateTime.add(@newest, 301, :second)).stale
    end

    test "nil before any block is indexed" do
      assert Throughput.compute(@newest) == nil

      block_at(10, 0, consensus: false)
      assert Throughput.compute(@newest) == nil
    end
  end
end
