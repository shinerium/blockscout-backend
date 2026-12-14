# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule BlockScoutWeb.Schemas.API.V2.Shinerium.ControlBlock do
  @moduledoc """
  A control block of the Shinerium chain in the list of control blocks: the
  epoch of its number as it starts, and the record it carries of the epoch it
  ends (block-explorer-plan 11.46).
  """
  require OpenApiSpex

  alias BlockScoutWeb.Schemas.API.V2.General
  alias OpenApiSpex.Schema

  @ended_epoch %Schema{
    type: :object,
    nullable: true,
    description:
      "The epoch the control block ends, the one before, whose record it carries. Null for control block 0, " <>
        "which ends none.",
    properties: %{
      number: %Schema{type: :integer, minimum: 0, nullable: false},
      first_block_number: %Schema{type: :integer, nullable: false},
      qcs: %Schema{
        type: :integer,
        nullable: true,
        description: "The quorum certificates its blocks carry; null until the explorer has stored its end."
      },
      signed: %Schema{
        type: :integer,
        nullable: true,
        description: "The signatures its members gave those certificates; null until its end is stored."
      },
      absent_kept: %Schema{type: :integer, nullable: true},
      joined_count: %Schema{
        type: :integer,
        nullable: true,
        description: "The nodes that joined the committee at its end; null until its end is stored."
      },
      removed_count: %Schema{
        type: :integer,
        nullable: true,
        description: "The members that left the committee at its end; null until its end is stored."
      }
    },
    required: [:number, :first_block_number, :qcs, :signed, :absent_kept, :joined_count, :removed_count],
    additionalProperties: false
  }

  OpenApiSpex.schema(%{
    title: "ShineriumControlBlock",
    type: :object,
    properties: %{
      number: %Schema{
        type: :integer,
        minimum: 0,
        nullable: false,
        description: "Its number, the epoch it starts."
      },
      hash: General.FullHash,
      timestamp: General.Timestamp,
      carrier_block_number: %Schema{
        type: :integer,
        nullable: true,
        description: "The block that carries it; null for the genesis's."
      },
      committee_hash: General.FullHashNullable,
      committee_size: %Schema{
        type: :integer,
        nullable: false,
        description: "The members of the committee it seats."
      },
      ended_epoch: @ended_epoch
    },
    required: [
      :number,
      :hash,
      :timestamp,
      :carrier_block_number,
      :committee_hash,
      :committee_size,
      :ended_epoch
    ],
    additionalProperties: false
  })
end
