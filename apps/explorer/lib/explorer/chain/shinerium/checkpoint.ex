# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule Explorer.Chain.Shinerium.Checkpoint do
  @moduledoc """
  The sync checkpoint that a node starts from when it joins a network that has
  run for more than a week, or comes back after being away that long
  (`--checkpoint number:hash:time`; the node's
  docs/operations/update-distribution.md, "Joining a running network").

  It is the explorer's own node's `smartfhs_checkpoint`: the final block that
  ended the previous epoch, on which the epoch `epoch` starts (block-explorer-plan
  11.37). A checkpoint is worth what its source is, so beside it the explorer says
  whether it has indexed that block with the same hash and time, and names the
  chain's genesis block, for a reader to compare it with a second source.
  """

  require Logger

  import Ecto.Query, only: [from: 2]

  alias Explorer.Chain.Block
  alias Explorer.Repo

  @type t :: %{
          checkpoint: String.t(),
          number: non_neg_integer(),
          hash: String.t(),
          time: non_neg_integer(),
          epoch: non_neg_integer() | nil,
          indexed: boolean(),
          genesis_hash: String.t() | nil
        }

  @doc """
  The explorer's node's checkpoint, with what the explorer's index says of it.
  `{:error, :not_found}` when the node gives none: it does not serve the
  `smartfhs` namespace, its consensus is not running, or the answer is not a
  checkpoint.
  """
  @spec fetch() :: {:ok, t()} | {:error, :not_found}
  def fetch do
    request = EthereumJSONRPC.request(%{id: 0, method: "smartfhs_checkpoint", params: []})

    with {:ok, answer} <- EthereumJSONRPC.json_rpc(request, Application.get_env(:explorer, :json_rpc_named_arguments)),
         {:ok, checkpoint} <- parse(answer) do
      {:ok, Map.merge(checkpoint, %{indexed: indexed?(checkpoint), genesis_hash: genesis_hash()})}
    else
      {:error, reason} ->
        Logger.warning("Shinerium checkpoint: smartfhs_checkpoint failed: #{inspect(reason)}")
        {:error, :not_found}

      :error ->
        {:error, :not_found}
    end
  end

  @doc """
  The node's answer, if it is a checkpoint whose text names its own number, hash
  and time.
  """
  @spec parse(term()) ::
          {:ok,
           %{
             checkpoint: String.t(),
             number: non_neg_integer(),
             hash: String.t(),
             time: non_neg_integer(),
             epoch: non_neg_integer() | nil
           }}
          | :error
  def parse(%{"checkpoint" => text, "number" => number, "hash" => hash, "time" => time} = answer)
      when is_binary(text) and is_binary(hash) and is_integer(number) and number >= 0 and is_integer(time) and
             time >= 0 do
    hash = String.downcase(hash)

    if hash =~ ~r/\A0x[0-9a-f]{64}\z/ and String.downcase(text) == "#{number}:#{hash}:#{time}" do
      {:ok, %{checkpoint: "#{number}:#{hash}:#{time}", number: number, hash: hash, time: time, epoch: epoch(answer)}}
    else
      :error
    end
  end

  def parse(_answer), do: :error

  defp epoch(%{"epoch" => epoch}) when is_integer(epoch) and epoch >= 0, do: epoch
  defp epoch(_answer), do: nil

  defp indexed?(%{number: number, hash: hash, time: time}) do
    case Repo.replica().one(
           from(b in Block, where: b.number == ^number and b.consensus == true, select: {b.hash, b.timestamp})
         ) do
      {block_hash, timestamp} -> to_string(block_hash) == hash and DateTime.to_unix(timestamp) == time
      nil -> false
    end
  end

  defp genesis_hash do
    case Repo.replica().one(from(b in Block, where: b.number == 0 and b.consensus == true, select: b.hash)) do
      nil -> nil
      hash -> to_string(hash)
    end
  end
end
