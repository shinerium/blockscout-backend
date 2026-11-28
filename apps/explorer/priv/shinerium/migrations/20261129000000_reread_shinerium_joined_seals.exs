# SPDX-License-Identifier: LicenseRef-Blockscout
defmodule Explorer.Repo.Shinerium.Migrations.RereadShineriumJoinedSeals do
  use Ecto.Migration

  # The ended epochs at whose end a node joined were stored with no seal: the
  # explorer read it from the control block's own nonce, which FHS-C leaves at
  # zero (block-explorer-plan 11.36). The node's 0.2.6 gives each join its
  # seal (BH-20). Marking these records incomplete has the epochs fetcher read
  # them again once, as it does for a record stored without `correlated` and
  # `slow`, and it writes each one back complete, now with its join's seal.
  def up do
    execute("""
    UPDATE shinerium_epochs
    SET record_complete = false
    WHERE ended_at IS NOT NULL
      AND joined_seal_nonce IS NULL
      AND jsonb_typeof(joined) = 'array'
      AND joined <> '[]'::jsonb
    """)
  end

  def down, do: :ok
end
