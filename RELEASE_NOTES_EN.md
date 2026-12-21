# BarbaCraft 0.5.0-alpha13-dev.17

The component summary, recipe ordering, and detail label now share one progression evaluation. A trained profession-rank ceiling is distinct from a recipe's gray threshold: a learned recipe that remains colored at 225/225 is shown as “Profession rank cap reached,” blocked until the next rank is learned; the genuinely gray Silk Bandage remains “No gain.” Unknown or contradictory data does not become an absence of progression.

Detail labels are shorter and, where verified thresholds agree with current difficulty, show the current rank and the next color threshold. The complete range remains available on hover. Profession skill-line 129 is displayed as “Secourisme” in French.

The native `common-insideframe` texture in Merchant Reputation is anchored to the pane bounds and no longer requests its unconstrained intrinsic atlas dimensions, which could overflow the pane.

Offline checks: all 26 Lua suites passed. In-client rendering, progression calculations, and taint behavior still require in-game validation. Dev.17 is not installed automatically.
