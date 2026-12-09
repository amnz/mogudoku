class_name BoardGenerator
extends RefCounted

const DIRS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]


static func generate(n: int, seed_val: int = 0) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if seed_val > 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	var max_restarts: int = 200
	for _restart in range(0, max_restarts):
		var sol_cols: Array[int] = _place_moles(n, rng)
		if sol_cols.is_empty():
			continue
		var sol_dict: Dictionary[Vector2i, bool] = {}
		var sol_vec: Array[Vector2i] = []
		for r in range(0, n):
			var pos: Vector2i = Vector2i(r, sol_cols[r])
			sol_dict[pos] = true
			sol_vec.append(pos)
		var regions: Array = _grow_regions(n, sol_cols, rng)
		if regions.is_empty():
			continue
		for _step in range(0, 60):
			var sols: Array = _count_solutions(regions, n, 2)
			if sols.size() == 1:
				return {
					"size": n,
					"regions": regions,
					"solution": sol_vec
				}
			if sols.is_empty():
				break
			var alt: Array = sols[0]
			if _same_solution(alt, sol_dict):
				alt = sols[1]
			var diff_cells: Array[Vector2i] = []
			for cell_var in alt:
				var cell: Vector2i = cell_var
				if not sol_dict.has(cell):
					diff_cells.append(cell)
			_shuffle_array(diff_cells, rng)
			var repaired: bool = false
			for cell: Vector2i in diff_cells:
				var r: int = int(cell.x)
				var c: int = int(cell.y)
				var old_rid: int = int(regions[r][c])
				var nb_list: Array[int] = []
				for dir: Vector2i in DIRS:
					var nr: int = r + int(dir.x)
					var nc: int = c + int(dir.y)
					if nr >= 0 and nr < n and nc >= 0 and nc < n:
						var nrid: int = int(regions[nr][nc])
						if nrid != old_rid and not nb_list.has(nrid):
							nb_list.append(nrid)
				if nb_list.is_empty():
					continue
				if not _is_connected(regions, n, old_rid, cell):
					continue
				nb_list.sort()
				var alt_rids: Dictionary[int, bool] = {}
				for acell_var in alt:
					var acell: Vector2i = acell_var
					if acell != cell:
						alt_rids[regions[acell.x][acell.y]] = true
				var kill_rids: Array[int] = []
				var other_rids: Array[int] = []
				for rid: int in nb_list:
					if alt_rids.has(rid):
						kill_rids.append(rid)
					else:
						other_rids.append(rid)
				if not kill_rids.is_empty():
					regions[r][c] = kill_rids[rng.randi() % kill_rids.size()]
				else:
					regions[r][c] = other_rids[rng.randi() % other_rids.size()]
				repaired = true
				break
			if not repaired:
				break
	if seed_val > 0:
		return generate(n, seed_val + 7919)
	return generate(n, 0)


static func _place_moles(n: int, rng: RandomNumberGenerator) -> Array[int]:
	var solution: Array[int] = []
	solution.resize(n)
	solution.fill(-1)
	if _place_moles_bt(0, n, solution, rng):
		return solution
	return []


static func _place_moles_bt(row: int, n: int, solution: Array[int], rng: RandomNumberGenerator) -> bool:
	if row == n:
		return true
	var cands: Array[int] = []
	for c in range(0, n):
		cands.append(c)
	_shuffle_array(cands, rng)
	for c_var: int in cands:
		var c: int = int(c_var)
		var used: bool = false
		for prev_r in range(0, row):
			if int(solution[prev_r]) == c:
				used = true
				break
		if used:
			continue
		if row > 0 and absi(int(solution[row - 1]) - c) <= 1:
			continue
		solution[row] = c
		if _place_moles_bt(row + 1, n, solution, rng):
			return true
		solution[row] = -1
	return false


static func _grow_regions(n: int, sol_cols: Array[int], rng: RandomNumberGenerator) -> Array:
	var regions: Array = []
	for r in range(0, n):
		var row_arr: Array[int] = []
		row_arr.resize(n)
		row_arr.fill(-1)
		regions.append(row_arr)
	var frontiers: Array = []
	for i in range(0, n):
		frontiers.append([])
	for r in range(0, n):
		var c: int = int(sol_cols[r])
		regions[r][c] = r
		for dir: Vector2i in DIRS:
			var nr: int = r + int(dir.x)
			var nc: int = c + int(dir.y)
			if nr >= 0 and nr < n and nc >= 0 and nc < n:
				frontiers[r].append(Vector2i(nr, nc))
	var filled: int = n
	var total: int = n * n
	while filled < total:
		var active: Array[int] = []
		for i in range(0, n):
			if not frontiers[i].is_empty():
				active.append(i)
		if active.is_empty():
			return []
		var rid: int = int(active[rng.randi() % active.size()])
		var f_arr: Array = frontiers[rid]
		var idx: int = rng.randi() % f_arr.size()
		var cell: Vector2i = f_arr[idx]
		f_arr.remove_at(idx)
		if int(regions[cell.x][cell.y]) != -1:
			continue
		regions[cell.x][cell.y] = rid
		filled += 1
		for dir: Vector2i in DIRS:
			var nr: int = int(cell.x) + int(dir.x)
			var nc: int = int(cell.y) + int(dir.y)
			if nr >= 0 and nr < n and nc >= 0 and nc < n and int(regions[nr][nc]) == -1:
				f_arr.append(Vector2i(nr, nc))
	return regions


static func _is_connected(regions: Array, n: int, rid: int, exclude: Vector2i) -> bool:
	var cells: Dictionary = {}
	var start: Vector2i = Vector2i(-1, -1)
	for r in range(0, n):
		for c in range(0, n):
			var pos: Vector2i = Vector2i(r, c)
			if int(regions[r][c]) == rid and pos != exclude:
				cells[pos] = true
				if start.x == -1:
					start = pos
	if cells.is_empty():
		return false
	var visited: Dictionary = {start: true}
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var cur: Vector2i = stack.pop_back()
		for dir: Vector2i in DIRS:
			var nb: Vector2i = cur + dir
			if cells.has(nb) and not visited.has(nb):
				visited[nb] = true
				stack.append(nb)
	return visited.size() == cells.size()


static func _count_solutions(regions: Array, n: int, limit: int) -> Array:
	var region_cells: Array = []
	for i in range(0, n):
		region_cells.append([])
	for r in range(0, n):
		for c in range(0, n):
			region_cells[regions[r][c]].append(Vector2i(r, c))
	var used_rows: Array[bool] = []
	used_rows.resize(n)
	used_rows.fill(false)
	var used_cols: Array[bool] = []
	used_cols.resize(n)
	used_cols.fill(false)
	var used_regions: Array[bool] = []
	used_regions.resize(n)
	used_regions.fill(false)
	var adj_count: Array = []
	for r in range(0, n):
		var arow: Array[int] = []
		arow.resize(n)
		arow.fill(0)
		adj_count.append(arow)
	var placed: Array[Vector2i] = []
	var solutions: Array = []
	_solve_mrv(0, n, limit, region_cells, used_rows, used_cols, used_regions, adj_count, placed, solutions)
	return solutions


static func _solve_mrv(depth: int, n: int, limit: int, region_cells: Array, used_rows: Array[bool], used_cols: Array[bool], used_regions: Array[bool], adj_count: Array, placed: Array[Vector2i], solutions: Array) -> void:
	if solutions.size() >= limit:
		return
	if depth == n:
		solutions.append(placed.duplicate())
		return
	var best_reg: int = -1
	var best_cands: Array[Vector2i] = []
	var min_len: int = 9999
	for reg in range(0, n):
		if used_regions[reg]:
			continue
		var cands: Array[Vector2i] = []
		for cell_var in region_cells[reg]:
			var cell: Vector2i = cell_var
			var r: int = int(cell.x)
			var c: int = int(cell.y)
			if not used_rows[r] and not used_cols[c] and int(adj_count[r][c]) == 0:
				cands.append(cell)
		var l: int = cands.size()
		if l == 0:
			return
		if l < min_len:
			min_len = l
			best_reg = reg
			best_cands = cands
			if min_len == 1:
				break
	used_regions[best_reg] = true
	for cell: Vector2i in best_cands:
		var r: int = int(cell.x)
		var c: int = int(cell.y)
		used_rows[r] = true
		used_cols[c] = true
		for dr in range(-1, (1) + 1):
			var nr: int = r + dr
			if nr >= 0 and nr < n:
				for dc in range(-1, (1) + 1):
					var nc: int = c + dc
					if nc >= 0 and nc < n:
						adj_count[nr][nc] += 1
		placed.append(cell)
		_solve_mrv(depth + 1, n, limit, region_cells, used_rows, used_cols, used_regions, adj_count, placed, solutions)
		placed.pop_back()
		for dr in range(-1, (1) + 1):
			var nr: int = r + dr
			if nr >= 0 and nr < n:
				for dc in range(-1, (1) + 1):
					var nc: int = c + dc
					if nc >= 0 and nc < n:
						adj_count[nr][nc] -= 1
		used_rows[r] = false
		used_cols[c] = false
		if solutions.size() >= limit:
			break
	used_regions[best_reg] = false


static func _same_solution(sol_arr: Array, sol_dict: Dictionary) -> bool:
	if sol_arr.size() != sol_dict.size():
		return false
	for cell in sol_arr:
		if not sol_dict.has(cell):
			return false
	return true


static func _shuffle_array(arr: Array, rng: RandomNumberGenerator) -> void:
	var i: int = arr.size() - 1
	while i > 0:
		var j: int = rng.randi() % (i + 1)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
		i -= 1
