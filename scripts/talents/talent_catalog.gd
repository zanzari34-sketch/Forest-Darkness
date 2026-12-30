extends RefCounted
## Tree data is in tree_nodes.tres. Add nodes and edges there without changing game code.
const DATA := preload("res://scripts/talents/tree_nodes.tres")
const STARTS := {"zombie": "start_z", "bat": "start_b"}

static func build() -> Dictionary:
	var data: Dictionary = DATA.data.duplicate(true)
	for id in data["nodes"]:
		var pos: Array = data["nodes"][id]["pos"]
		data["nodes"][id]["pos"] = Vector2(float(pos[0]), float(pos[1]))
	return data

static func adjacency(edges: Array) -> Dictionary:
	var links: Dictionary = {}
	for pair in edges:
		var a := String(pair[0])
		var b := String(pair[1])
		if not links.has(a): links[a] = []
		if not links.has(b): links[b] = []
		links[a].append(b)
		links[b].append(a)
	return links

static func paths(links: Dictionary, start: String, allowed: Array) -> Dictionary:
	var result := {start: [start]}
	var queue: Array = [start]
	var index := 0
	while index < queue.size():
		var current := String(queue[index])
		index += 1
		for next in links.get(current, []):
			if result.has(next) or not allowed.has(next): continue
			result[next] = result[current] + [next]
			queue.append(next)
	return result

static func is_allowed(nodes: Dictionary, start: String, id: String) -> bool:
	if not nodes.has(id): return false
	var owner := String(nodes[id].get("owner", "shared"))
	return owner == "shared" or (owner == "zombie" and start == STARTS["zombie"]) or (owner == "bat" and start == STARTS["bat"])

static func can_buy(links: Dictionary, start: String, owned: Array, id: String, nodes: Dictionary) -> bool:
	if id in STARTS.values() or owned.has(id) or not is_allowed(nodes, start, id): return false
	for neighbor in links.get(id, []):
		if neighbor == start or owned.has(neighbor): return true
	return false

static func can_refund(links: Dictionary, start: String, owned: Array, id: String) -> bool:
	if not owned.has(id): return false
	var remaining := owned.duplicate()
	remaining.erase(id)
	var reachable := paths(links, start, remaining)
	for node in remaining:
		if not reachable.has(node): return false
	return true

static func legacy_refund(ids: Array) -> int:
	var costs := {"rotting_stamina":100,"echo_followup":100,"iron_hide":60,"tough_membrane":60,"quickstep":75,"echo_resonance":75,"grave_sweep":90,"keen_hunt":90}
	var total := 0
	var seen: Array = []
	for id in ids:
		if not seen.has(id):
			total += int(costs.get(id, 0))
			seen.append(id)
	return total

static func route(links: Dictionary, start: String, owned: Array, target: String, nodes: Dictionary) -> Array:
	if target.is_empty() or (target in STARTS.values() and target != start): return []
	if not is_allowed(nodes, start, target): return []
	var distance := {start: 0.0}
	var previous: Dictionary = {}
	var open: Array = [start]
	var closed: Array = []
	while not open.is_empty():
		var best_index := 0
		for i in range(1, open.size()):
			if float(distance[open[i]]) < float(distance[open[best_index]]): best_index = i
		var current := String(open[best_index])
		open.remove_at(best_index)
		if current == target:
			var result: Array = [current]
			while previous.has(current):
				current = String(previous[current])
				result.push_front(current)
			return result
		closed.append(current)
		for next in links.get(current, []):
			if closed.has(next) or (next in STARTS.values() and next != start): continue
			if not is_allowed(nodes, start, next): continue
			var candidate := float(distance[current]) + (0.1 if owned.has(next) else 1.0)
			if not distance.has(next) or candidate < float(distance[next]):
				distance[next] = candidate
				previous[next] = current
				if not open.has(next): open.append(next)
	return []
