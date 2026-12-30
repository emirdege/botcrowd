class_name BotcrowdEconomy
extends RefCounted
## Describes what one game sells. Every game is different, so Claude writes a subclass for each one:
## coins or no coins, lives, ads, packs, one-time unlocks, or only some of these.
## Nothing here may reach a real store or ad network. buy() calls the game's own rule for "the purchase went through".

## What can be bought at this moment. Leave out things the shop would not show now. Each one is a Dictionary:
##   id      name used in the report
##   pay     "coins", "ad" or "money"
##   price   coins, or the price tag in real money. Not used for ads
##   helps   when a player would want it:
##             "lives"  cannot play on without waiting      "hint"   stuck, wants the answer or a push
##             "power"  makes winning easier                 "looks"  only for show
##             "coins"  a pack of coins (add "gives": how many)
func offers() -> Array[Dictionary]: return []
func coins() -> int: return 0
## Does the purchase with the game's own rules. false if the game refuses.
func buy(_id: String) -> bool: return false
## Change or add spending types for this game, for example {"small": {"budget": 1.0}}.
func spenders() -> Dictionary: return {}
