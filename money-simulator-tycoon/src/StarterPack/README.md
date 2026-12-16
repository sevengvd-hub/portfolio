# StarterPack

PvP weapons are **not** placed here (that would give them to every player on spawn).

Unlockable tools (`CashBlaster`, `CoinCannon`, `BillBazooka`) are created at runtime by
`PvPService.grantTool` when the player reaches the Cash-earned thresholds in `PvPConfig`.

Optional: author Tool templates in Studio under `ServerStorage.WeaponTemplates` and point
`PvPService.grantTool` at that folder for custom meshes/VFX.
