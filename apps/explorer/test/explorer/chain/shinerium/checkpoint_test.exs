# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule Explorer.Chain.Shinerium.CheckpointTest do
  use ExUnit.Case, async: true

  alias Explorer.Chain.Shinerium.Checkpoint

  # The node's smartfhs_checkpoint as the user read it on 29 November
  # (bft/fhs_service.go, FHSCheckpoint): number, time and epoch are JSON numbers.
  @hash "0xb5814956101f749813b2e1e7f20932c003ed5f5644077fa9ea6173d304cc6557"
  @answer %{
    "checkpoint" => "1146030:#{@hash}:1795968362",
    "number" => 1_146_030,
    "hash" => @hash,
    "time" => 1_795_968_362,
    "epoch" => 4819
  }

  describe "parse/1" do
    test "the node's checkpoint" do
      assert Checkpoint.parse(@answer) ==
               {:ok,
                %{
                  checkpoint: "1146030:#{@hash}:1795968362",
                  number: 1_146_030,
                  hash: @hash,
                  time: 1_795_968_362,
                  epoch: 4819
                }}
    end

    test "a hash in capitals is given as the node writes it, and an answer without its epoch has none" do
      upper = "0x" <> String.upcase(String.trim_leading(@hash, "0x"))
      answer = %{@answer | "hash" => upper, "checkpoint" => "1146030:#{upper}:1795968362"} |> Map.delete("epoch")

      assert {:ok, %{checkpoint: "1146030:" <> @hash <> ":1795968362", hash: @hash, epoch: nil}} =
               Checkpoint.parse(answer)
    end

    test "an answer whose text names another block, or that is no checkpoint, is refused" do
      for answer <- [
            %{@answer | "checkpoint" => "1146031:#{@hash}:1795968362"},
            %{@answer | "checkpoint" => "1146030:#{@hash}:1795968363"},
            %{@answer | "checkpoint" => "1146030:0x#{String.duplicate("0", 64)}:1795968362"},
            %{@answer | "hash" => "0x1234", "checkpoint" => "1146030:0x1234:1795968362"},
            %{@answer | "number" => "0x117c4e"},
            %{@answer | "time" => -1},
            Map.delete(@answer, "time"),
            nil,
            "1146030:#{@hash}:1795968362"
          ] do
        assert Checkpoint.parse(answer) == :error
      end
    end
  end
end
