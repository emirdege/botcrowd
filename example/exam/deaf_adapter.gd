extends "res://example/exam/adapter.gd"
## Broken on purpose: turn() does nothing. try.gd must notice, and not praise a value that was never played.
func turn(_level: int, _id: String, _value: float) -> void: pass
