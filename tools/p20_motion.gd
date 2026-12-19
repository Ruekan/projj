extends RefCounted

## Bei schräger Kamera auch kleine seitliche Abweichungen früh korrigieren.
static func keys(offset: Vector2, right: Vector2) -> Vector2:
	var ahead := offset.clamp(Vector2(-6,-6),Vector2(6,6))
	var dir := Vector2(ahead.dot(right),ahead.dot(Vector2(-right.y,right.x))).normalized()
	return Vector2(signf(dir.x) if absf(dir.x)>0.38268 else 0.0,signf(dir.y) if absf(dir.y)>0.38268 else 0.0)
