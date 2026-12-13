# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule BlockScoutWeb.Schemas.API.V2.Shinerium.Throughput.Window do
  @moduledoc """
  One window of the chain's throughput: its seconds, its blocks and their
  transactions, and their rate (block-explorer-plan 11.44).
  """
  require OpenApiSpex

  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "ShineriumThroughputWindow",
    type: :object,
    properties: %{
      seconds: %Schema{type: :integer, minimum: 1, nullable: false, description: "The window's length, in seconds."},
      blocks: %Schema{
        type: :integer,
        minimum: 0,
        nullable: false,
        description: "The consensus blocks whose time falls in the window."
      },
      transactions: %Schema{type: :integer, minimum: 0, nullable: false, description: "Their transactions."},
      tps: %Schema{
        type: :number,
        minimum: 0,
        nullable: false,
        description: "Transactions per second: the transactions divided by the seconds, to two decimals."
      }
    },
    required: [:seconds, :blocks, :transactions, :tps],
    additionalProperties: false
  })
end

defmodule BlockScoutWeb.Schemas.API.V2.Shinerium.Throughput do
  @moduledoc """
  This module defines the schema of the chain's transactions per second of late
  (block-explorer-plan 11.44).
  """
  require OpenApiSpex

  alias BlockScoutWeb.Schemas.API.V2.General
  alias BlockScoutWeb.Schemas.API.V2.Shinerium.Throughput.Window
  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "ShineriumThroughput",
    description:
      "The transactions per second of the last minute and of the last ten seconds, in the whole seconds before " <>
        "the newest indexed block.",
    type: :object,
    properties: %{
      block_number: %Schema{
        type: :integer,
        minimum: 0,
        nullable: false,
        description: "The newest indexed block, at whose second the windows end."
      },
      block_timestamp: General.Timestamp,
      is_stale: %Schema{
        type: :boolean,
        nullable: false,
        description: "The newest indexed block is more than five minutes old: the chain or the index has stopped."
      },
      minute: Window,
      ten_seconds: Window
    },
    required: [:block_number, :block_timestamp, :is_stale, :minute, :ten_seconds],
    additionalProperties: false
  })
end
