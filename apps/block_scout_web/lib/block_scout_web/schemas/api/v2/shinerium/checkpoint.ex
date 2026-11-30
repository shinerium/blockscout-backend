# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule BlockScoutWeb.Schemas.API.V2.Shinerium.Checkpoint do
  @moduledoc """
  This module defines the schema of the sync checkpoint of the explorer's node
  (block-explorer-plan 11.37).
  """
  require OpenApiSpex

  alias BlockScoutWeb.Schemas.API.V2.General
  alias BlockScoutWeb.Schemas.Helper
  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "ShineriumCheckpoint",
    description:
      "The block a node that joins the network, or comes back after more than a week, starts from: the explorer's " <>
        "node's smartfhs_checkpoint.",
    type: :object,
    properties: %{
      checkpoint: %Schema{
        type: :string,
        pattern: ~r/^[0-9]+:0x[0-9a-f]{64}:[0-9]+$/,
        nullable: false,
        description: "What the node is started with: --checkpoint <number:hash:time>."
      },
      number: %Schema{type: :integer, minimum: 0, nullable: false, description: "The block's number."},
      hash: General.FullHash,
      time: %Schema{type: :integer, minimum: 0, nullable: false, description: "The block's time, in Unix seconds."},
      timestamp: General.Timestamp,
      epoch: %Schema{
        type: :integer,
        minimum: 0,
        nullable: true,
        description: "The epoch that starts on the block: the block ended the previous one."
      },
      is_indexed: %Schema{
        type: :boolean,
        nullable: false,
        description: "Whether the explorer has indexed the block with the same hash and time."
      },
      genesis_hash:
        Helper.describe_inline(
          General.FullHashNullable.schema(),
          "The hash of the chain's block 0: a checkpoint belongs to one chain."
        )
    },
    required: [:checkpoint, :number, :hash, :time, :timestamp, :epoch, :is_indexed, :genesis_hash],
    additionalProperties: false
  })
end
