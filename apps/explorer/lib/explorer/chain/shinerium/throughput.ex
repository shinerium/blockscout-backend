# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule Explorer.Chain.Shinerium.Throughput do
  @moduledoc """
  The chain's transactions per second of late, which the home page shows beside
  the average block time (block-explorer-plan 11.44): the transactions of the
  consensus blocks of the last minute, and of the last ten seconds, each divided
  by its window's seconds.

  The windows end at the newest indexed block, not at the clock. An index that
  runs some seconds behind the chain, as under a load test, then gives the rate
  at its head rather than a part of it. Block times are whole seconds, with
  several blocks to a second, and the newest block's own second may not be
  indexed whole yet, so a window is the whole seconds before it:
  `[newest - seconds, newest)`.

  A newest block more than five minutes old is stale. The chain does not wait
  that long between blocks even when idle (it backs its empty blocks off to
  three minutes), so the chain or the index has stopped, and the last rate is
  not a rate of now.

  One query counts both windows. The answer is kept for three seconds, so that
  pages asking for it every few seconds cost the database one query in that time.
  """

  import Ecto.Query, only: [from: 2]

  alias Explorer.Chain.{Block, Transaction}
  alias Explorer.Repo

  use Explorer.Chain.MapCache,
    name: :shinerium_throughput,
    key: :latest,
    global_ttl: :timer.seconds(3),
    ttl_check_interval: :timer.seconds(1)

  @minute 60
  @ten_seconds 10
  @stale_after 300

  @type window :: %{
          seconds: pos_integer(),
          blocks: non_neg_integer(),
          transactions: non_neg_integer(),
          tps: float()
        }

  @type t :: %{
          block_number: non_neg_integer(),
          block_timestamp: DateTime.t(),
          stale: boolean(),
          minute: window(),
          ten_seconds: window()
        }

  @doc """
  The throughput at the newest indexed block, as kept for three seconds; `nil`
  while no block is indexed.
  """
  @spec fetch() :: t() | nil
  def fetch, do: get(:latest)

  @doc """
  The throughput at the newest indexed block, read from the database now. `now`
  is the time the block's age is measured against.
  """
  @spec compute(DateTime.t()) :: t() | nil
  def compute(now) do
    case newest_block() do
      nil ->
        nil

      %{number: number, timestamp: timestamp} ->
        counts = count(timestamp)

        %{
          block_number: number,
          block_timestamp: timestamp,
          stale: DateTime.diff(now, timestamp, :second) > @stale_after,
          minute: window(@minute, counts.blocks, counts.transactions),
          ten_seconds: window(@ten_seconds, counts.recent_blocks, counts.recent_transactions)
        }
    end
  end

  defp handle_fallback(:latest) do
    case compute(DateTime.utc_now()) do
      nil -> {:return, nil}
      throughput -> {:update, throughput}
    end
  end

  defp handle_fallback(_key), do: {:return, nil}

  defp newest_block do
    Repo.one(
      from(b in Block,
        where: b.consensus == true,
        order_by: [desc: b.number],
        limit: 1,
        select: %{number: b.number, timestamp: b.timestamp}
      )
    )
  end

  # The windows' bounds are values, not a subquery: with them the planner reads
  # the window's blocks by their time and their transactions by block, where a
  # bound it cannot see would make it scan every transaction.
  defp count(newest) do
    minute_from = DateTime.add(newest, -@minute, :second)
    ten_seconds_from = DateTime.add(newest, -@ten_seconds, :second)

    Repo.one(
      from(b in Block,
        left_join: t in Transaction,
        on: t.block_hash == b.hash,
        where: b.consensus == true and b.timestamp >= ^minute_from and b.timestamp < ^newest,
        select: %{
          blocks: count(b.hash, :distinct),
          transactions: count(t.hash),
          recent_blocks: filter(count(b.hash, :distinct), b.timestamp >= ^ten_seconds_from),
          recent_transactions: filter(count(t.hash), b.timestamp >= ^ten_seconds_from)
        }
      )
    )
  end

  defp window(seconds, blocks, transactions) do
    %{seconds: seconds, blocks: blocks, transactions: transactions, tps: Float.round(transactions / seconds, 2)}
  end
end
