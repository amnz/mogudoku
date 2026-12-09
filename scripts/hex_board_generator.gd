class_name HexBoardGenerator
extends RefCounted

const HEX_DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]
const PALETTE_REF: Array[Color] = [Color("#F5A3B7"), Color("#7DC4E8"), Color("#8FD18E"), Color("#F7D46B"), Color("#C3A6E8"), Color("#F5A875"), Color("#6EC9BD"), Color("#8E9FE8"), Color("#E67E7E"), Color("#C9D977"), Color("#D6B494")]


static func generate(radius: int, seed_val: int = 0) -> Dictionary:
	var r_clamped: int = clampi(radius, 2, 5)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if seed_val > 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	var geom: Dictionary = _build_geometry(r_clamped)
	var coords: Array = geom["coords"]
	var neighbors: Array = geom["neighbors"]
	var conflicts: Array = geom["conflicts"]
	var axes: Array = geom["axes"]
	var lines: Array = geom["lines"]
	var cell_count: int = coords.size()
	var d: int = 2 * r_clamped + 1
	var best_fallback: Dictionary = {}
	var max_attempts: int = 240 if r_clamped <= 4 else 400
	for attempt in range(0, max_attempts):
		var sol: Array[int] = _place_moles(d, cell_count, axes[0], conflicts, rng)
		if sol.is_empty():
			continue
		var sol_set: Dictionary[int, bool] = {}
		for cid_var: int in sol:
			sol_set[int(cid_var)] = true
		var regions: Array[int] = _grow_regions(r_clamped, d, cell_count, sol, neighbors, rng)
		if regions.is_empty():
			continue
		var unique: bool = false
		for _step in range(0, 60):
			var sols: Array = _count_solutions(d, cell_count, regions, conflicts, 2)
			if sols.size() == 1:
				unique = true
				break
			if sols.is_empty():
				break
			var alt: Array = sols[0]
			if _same_solution(alt, sol_set):
				alt = sols[1]
			var diff_cells: Array[int] = []
			for c_var in alt:
				var cid: int = int(c_var)
				if not sol_set.has(cid):
					diff_cells.append(cid)
			_shuffle_int_array(diff_cells, rng)
			var repaired: bool = false
			for cid_var: int in diff_cells:
				var cid: int = int(cid_var)
				var old_rid: int = int(regions[cid])
				var nb_rids: Array[int] = []
				for nb_var in neighbors[cid]:
					var nrid: int = int(regions[int(nb_var)])
					if nrid != old_rid and not nb_rids.has(nrid):
						nb_rids.append(nrid)
				if nb_rids.is_empty():
					continue
				if not _is_connected(cell_count, regions, neighbors, old_rid, cid):
					continue
				nb_rids.sort()
				var alt_rids: Dictionary[int, bool] = {}
				for ac_var in alt:
					var acid: int = int(ac_var)
					if acid != cid:
						alt_rids[regions[acid]] = true
				var kill_rids: Array[int] = []
				var other_rids: Array[int] = []
				for rid_var: int in nb_rids:
					var rid: int = int(rid_var)
					if alt_rids.has(rid):
						kill_rids.append(rid)
					else:
						other_rids.append(rid)
				if not kill_rids.is_empty():
					regions[cid] = kill_rids[rng.randi() % kill_rids.size()]
				else:
					regions[cid] = other_rids[rng.randi() % other_rids.size()]
				repaired = true
				break
			if not repaired:
				break
		if not unique:
			continue
		var min_sz: int = _min_region_size(d, regions)
		if best_fallback.is_empty():
			var fb_regions: Array[int] = _optimize_region_colors(d, cell_count, regions, neighbors)
			best_fallback = _pack_result(r_clamped, d, coords, fb_regions, sol)
		if r_clamped >= 3 and min_sz < 2 and attempt < 90:
			continue
		if _is_human_solvable(d, cell_count, regions, conflicts, axes, lines):
			var opt_regions: Array[int] = _optimize_region_colors(d, cell_count, regions, neighbors)
			return _pack_result(r_clamped, d, coords, opt_regions, sol)
	if not best_fallback.is_empty():
		return best_fallback
	if seed_val > 0:
		return generate(r_clamped, seed_val + 7919)
	return generate(r_clamped, 0)


static func _pack_result(radius: int, d: int, coords: Array[Vector2i], regions: Array[int], sol: Array[int]) -> Dictionary:
	return {
		"shape": "hex",
		"radius": radius,
		"size": d,
		"coords": coords,
		"regions": regions.duplicate(),
		"solution": sol.duplicate()
	}


static func _build_geometry(radius: int) -> Dictionary:
	var coords: Array[Vector2i] = []
	var coord_to_id: Dictionary = {}
	for q in range(-radius, (radius) + 1):
		for r in range(-radius, (radius) + 1):
			var s: int = -q - r
			if s >= -radius and s <= radius:
				var v: Vector2i = Vector2i(q, r)
				coord_to_id[v] = coords.size()
				coords.append(v)
	var m: int = coords.size()
	var neighbors: Array = []
	var conflicts: Array = []
	var q_map: Dictionary = {}
	var r_map: Dictionary = {}
	var s_map: Dictionary = {}
	for i in range(0, m):
		var v: Vector2i = coords[i]
		var q: int = int(v.x)
		var r: int = int(v.y)
		var s: int = -q - r
		if not q_map.has(q):
			q_map[q] = []
		if not r_map.has(r):
			r_map[r] = []
		if not s_map.has(s):
			s_map[s] = []
		q_map[q].append(i)
		r_map[r].append(i)
		s_map[s].append(i)
		var nbs: Array[int] = []
		for dir: Vector2i in HEX_DIRS:
			var nv: Vector2i = v + dir
			if coord_to_id.has(nv):
				nbs.append(int(coord_to_id[nv]))
		neighbors.append(nbs)
		var confs: Array[int] = []
		for j in range(0, m):
			if i == j:
				continue
			var v2: Vector2i = coords[j]
			var s2: int = -int(v2.x) - int(v2.y)
			if int(v2.x) == q or int(v2.y) == r or s2 == s:
				confs.append(j)
		conflicts.append(confs)
	var q_lines: Array = []
	var r_lines: Array = []
	var s_lines: Array = []
	for k in range(-radius, (radius) + 1):
		q_lines.append(q_map[k])
		r_lines.append(r_map[k])
		s_lines.append(s_map[k])
	var axes: Array = [q_lines, r_lines, s_lines]
	var lines: Array = []
	for ax in axes:
		for line in ax:
			lines.append(line)
	return {
		"coords": coords,
		"neighbors": neighbors,
		"conflicts": conflicts,
		"axes": axes,
		"lines": lines
	}


static func _place_moles(d: int, cell_count: int, q_lines: Array, conflicts: Array, rng: RandomNumberGenerator) -> Array[int]:
	var blocked: Array[int] = []
	blocked.resize(cell_count)
	blocked.fill(0)
	var used_line: Array[bool] = []
	used_line.resize(d)
	used_line.fill(false)
	var placed: Array[int] = []
	if _place_moles_bt(0, d, q_lines, conflicts, blocked, used_line, placed, rng):
		return placed
	return []


static func _place_moles_bt(depth: int, d: int, q_lines: Array, conflicts: Array, blocked: Array[int], used_line: Array[bool], placed: Array[int], rng: RandomNumberGenerator) -> bool:
	if depth == d:
		return true
	var best_li: int = -1
	var best_cands: Array[int] = []
	var min_len: int = 9999
	for li in range(0, d):
		if used_line[li]:
			continue
		var cands: Array[int] = []
		for c_var in q_lines[li]:
			var cid: int = int(c_var)
			if int(blocked[cid]) == 0:
				cands.append(cid)
		if cands.is_empty():
			return false
		if cands.size() < min_len:
			min_len = cands.size()
			best_li = li
			best_cands = cands
			if min_len == 1:
				break
	_shuffle_int_array(best_cands, rng)
	used_line[best_li] = true
	for cid_var: int in best_cands:
		var cid: int = int(cid_var)
		blocked[cid] += 1
		for nb_var in conflicts[cid]:
			blocked[int(nb_var)] += 1
		placed.append(cid)
		if _place_moles_bt(depth + 1, d, q_lines, conflicts, blocked, used_line, placed, rng):
			return true
		placed.pop_back()
		blocked[cid] -= 1
		for nb_var in conflicts[cid]:
			blocked[int(nb_var)] -= 1
	used_line[best_li] = false
	return false


static func _grow_regions(radius: int, d: int, cell_count: int, sol: Array[int], neighbors: Array, rng: RandomNumberGenerator) -> Array[int]:
	var regions: Array[int] = []
	regions.resize(cell_count)
	regions.fill(-1)
	var frontiers: Array = []
	var sizes: Array[int] = []
	var caps: Array[int] = []
	sizes.resize(d)
	sizes.fill(1)
	caps.resize(d)
	caps.fill(999)
	for i in range(0, d):
		frontiers.append([])
		var seed_cell: int = int(sol[i])
		regions[seed_cell] = i
		for nb_var in neighbors[seed_cell]:
			frontiers[i].append(int(nb_var))
	var order: Array[int] = []
	for i in range(0, d):
		order.append(i)
	_shuffle_int_array(order, rng)
	if radius == 2:
		caps[order[0]] = 2
	elif radius == 3:
		caps[order[0]] = 2
		caps[order[1]] = 3
		caps[order[2]] = 3
	elif radius == 4:
		caps[order[0]] = 2
		caps[order[1]] = 2
		caps[order[2]] = 3
		caps[order[3]] = 3
	else:
		caps[order[0]] = 2
		caps[order[1]] = 2
		caps[order[2]] = 3
		caps[order[3]] = 3
		caps[order[4]] = 4
	var filled: int = d
	while filled < cell_count:
		var active: Array[int] = []
		for i in range(0, d):
			if not frontiers[i].is_empty() and int(sizes[i]) < int(caps[i]):
				active.append(i)
		if active.is_empty():
			for i in range(0, d):
				if not frontiers[i].is_empty():
					active.append(i)
		if active.is_empty():
			return []
		var rid: int = int(active[rng.randi() % active.size()])
		var f_arr: Array = frontiers[rid]
		var idx: int = rng.randi() % f_arr.size()
		var cid: int = int(f_arr[idx])
		f_arr.remove_at(idx)
		if int(regions[cid]) != -1:
			continue
		regions[cid] = rid
		sizes[rid] += 1
		filled += 1
		for nb_var in neighbors[cid]:
			var nb: int = int(nb_var)
			if int(regions[nb]) == -1:
				f_arr.append(nb)
	return regions


static func _is_connected(cell_count: int, regions: Array[int], neighbors: Array, rid: int, exclude: int) -> bool:
	var cells: Dictionary = {}
	var start: int = -1
	for i in range(0, cell_count):
		if int(regions[i]) == rid and i != exclude:
			cells[i] = true
			if start == -1:
				start = i
	if cells.is_empty():
		return false
	var visited: Dictionary = {start: true}
	var stack: Array[int] = [start]
	while not stack.is_empty():
		var cur: int = int(stack.pop_back())
		for nb_var in neighbors[cur]:
			var nb: int = int(nb_var)
			if cells.has(nb) and not visited.has(nb):
				visited[nb] = true
				stack.append(nb)
	return visited.size() == cells.size()


static func _count_solutions(d: int, cell_count: int, regions: Array[int], conflicts: Array, limit: int) -> Array:
	var reg_cells: Array = []
	for _i in range(0, d):
		reg_cells.append([])
	for cid in range(0, cell_count):
		reg_cells[regions[cid]].append(cid)
	var used_reg: Array[bool] = []
	used_reg.resize(d)
	used_reg.fill(false)
	var blocked: Array[int] = []
	blocked.resize(cell_count)
	blocked.fill(0)
	var placed: Array[int] = []
	var solutions: Array = []
	_solve_mrv(0, d, limit, reg_cells, conflicts, used_reg, blocked, placed, solutions)
	return solutions


static func _solve_mrv(depth: int, d: int, limit: int, reg_cells: Array, conflicts: Array, used_reg: Array[bool], blocked: Array[int], placed: Array[int], solutions: Array) -> void:
	if solutions.size() >= limit:
		return
	if depth == d:
		solutions.append(placed.duplicate())
		return
	var best_reg: int = -1
	var best_cands: Array[int] = []
	var min_len: int = 9999
	for reg in range(0, d):
		if used_reg[reg]:
			continue
		var cands: Array[int] = []
		for c_var in reg_cells[reg]:
			var cid: int = int(c_var)
			if int(blocked[cid]) == 0:
				cands.append(cid)
		var l: int = cands.size()
		if l == 0:
			return
		if l < min_len:
			min_len = l
			best_reg = reg
			best_cands = cands
			if min_len == 1:
				break
	used_reg[best_reg] = true
	for cid_var: int in best_cands:
		var cid: int = int(cid_var)
		blocked[cid] += 1
		for nb_var in conflicts[cid]:
			blocked[int(nb_var)] += 1
		placed.append(cid)
		_solve_mrv(depth + 1, d, limit, reg_cells, conflicts, used_reg, blocked, placed, solutions)
		placed.pop_back()
		blocked[cid] -= 1
		for nb_var in conflicts[cid]:
			blocked[int(nb_var)] -= 1
		if solutions.size() >= limit:
			break
	used_reg[best_reg] = false


static func _is_human_solvable(d: int, cell_count: int, regions: Array[int], conflicts: Array, axes: Array, lines: Array) -> bool:
	var state: Array[int] = []
	state.resize(cell_count)
	state.fill(0)
	var reg_groups: Array = []
	for _i in range(0, d):
		reg_groups.append([])
	for cid in range(0, cell_count):
		reg_groups[regions[cid]].append(cid)
	var all_groups: Array = []
	for rg in reg_groups:
		all_groups.append(rg)
	for lg in lines:
		all_groups.append(lg)
	var group_count: int = all_groups.size()
	var group_solved: Array[bool] = []
	group_solved.resize(group_count)
	group_solved.fill(false)
	var cell_groups: Array = []
	for _i in range(0, cell_count):
		cell_groups.append([])
	for gi in range(0, group_count):
		for c_var in all_groups[gi]:
			cell_groups[int(c_var)].append(gi)
	var full_conf_list: Array = []
	var full_conf_dict: Array = []
	for cid in range(0, cell_count):
		var cdict: Dictionary = {}
		for nb_var in conflicts[cid]:
			cdict[int(nb_var)] = true
		for rc_var in reg_groups[regions[cid]]:
			var rcid: int = int(rc_var)
			if rcid != cid:
				cdict[rcid] = true
		full_conf_dict.append(cdict)
		var clist: Array[int] = []
		for k in cdict.keys():
			clist.append(int(k))
		full_conf_list.append(clist)
	var axis_cell_line: Array = []
	for ax in axes:
		var lut: Array[int] = []
		lut.resize(cell_count)
		lut.fill(-1)
		for li in range(0, ax.size()):
			for c_var in ax[li]:
				lut[int(c_var)] = li
		axis_cell_line.append(lut)
	var placed_count: int = 0
	while placed_count < d:
		var progress: bool = false
		for gi in range(0, group_count):
			if group_solved[gi]:
				continue
			var cand: int = -1
			var cnt: int = 0
			for c_var in all_groups[gi]:
				var cid: int = int(c_var)
				if int(state[cid]) == 0:
					cand = cid
					cnt += 1
					if cnt > 1:
						break
			if cnt == 0:
				return false
			if cnt == 1:
				state[cand] = 2
				for nb_var in full_conf_list[cand]:
					var nb: int = int(nb_var)
					if int(state[nb]) == 0:
						state[nb] = 1
				for cgi_var in cell_groups[cand]:
					group_solved[int(cgi_var)] = true
				placed_count += 1
				progress = true
				break
		if progress:
			continue
		for gi in range(0, group_count):
			if group_solved[gi]:
				continue
			var cands: Array[int] = []
			for c_var in all_groups[gi]:
				var cid: int = int(c_var)
				if int(state[cid]) == 0:
					cands.append(cid)
			if cands.is_empty():
				return false
			var first_c: int = int(cands[0])
			for target_var in full_conf_list[first_c]:
				var target: int = int(target_var)
				if int(state[target]) != 0:
					continue
				var all_hit: bool = true
				for k in range(1, cands.size()):
					var cand_dict: Dictionary = full_conf_dict[cands[k]]
					if not cand_dict.has(target):
						all_hit = false
						break
				if all_hit:
					state[target] = 1
					progress = true
			if progress:
				break
		if progress:
			continue
		for ax_idx in range(0, 3):
			if progress:
				break
			var ax_lines: Array = axes[ax_idx]
			var lut: Array = axis_cell_line[ax_idx]
			var cand_regs: Array = []
			for r in range(0, d):
				if group_solved[r]:
					continue
				var lset: Array[int] = []
				for c_var in reg_groups[r]:
					var cid: int = int(c_var)
					if int(state[cid]) == 0:
						var li: int = int(lut[cid])
						if not lset.has(li):
							lset.append(li)
				if lset.size() <= 2:
					cand_regs.append({"r": r, "lines": lset})
			for i in range(0, cand_regs.size()):
				if progress:
					break
				for j in range(i + 1, cand_regs.size()):
					var r1: int = int(cand_regs[i]["r"])
					var r2: int = int(cand_regs[j]["r"])
					var base_lines: Array = cand_regs[i]["lines"]
					var union: Array[int] = base_lines.duplicate()
					for li_var in cand_regs[j]["lines"]:
						var li: int = int(li_var)
						if not union.has(li):
							union.append(li)
					if union.size() == 2:
						for li_var: int in union:
							var li: int = int(li_var)
							for c_var in ax_lines[li]:
								var cid: int = int(c_var)
								if int(state[cid]) == 0 and int(regions[cid]) != r1 and int(regions[cid]) != r2:
									state[cid] = 1
									progress = true
						if progress:
							break
		if progress:
			continue
		return false
	return true


static func _min_region_size(d: int, regions: Array[int]) -> int:
	var counts: Array[int] = []
	counts.resize(d)
	counts.fill(0)
	for rid_var: int in regions:
		counts[int(rid_var)] += 1
	var mn: int = 9999
	for c_var: int in counts:
		var c: int = int(c_var)
		if c < mn:
			mn = c
	return mn


static func _same_solution(sol_arr: Array, sol_set: Dictionary) -> bool:
	if sol_arr.size() != sol_set.size():
		return false
	for c_var in sol_arr:
		if not sol_set.has(int(c_var)):
			return false
	return true


static func _shuffle_int_array(arr: Array[int], rng: RandomNumberGenerator) -> void:
	var i: int = arr.size() - 1
	while i > 0:
		var j: int = rng.randi() % (i + 1)
		var tmp: int = int(arr[i])
		arr[i] = arr[j]
		arr[j] = tmp
		i -= 1


static func _optimize_region_colors(d: int, cell_count: int, regions: Array[int], neighbors: Array) -> Array[int]:
	var adj_pairs: Array[Vector2i] = []
	var seen_pairs: Dictionary = {}
	for i in range(0, cell_count):
		var ra: int = int(regions[i])
		for nb_var in neighbors[i]:
			var rb: int = int(regions[int(nb_var)])
			if ra != rb:
				var lo: int = mini(ra, rb)
				var hi: int = maxi(ra, rb)
				var key: Vector2i = Vector2i(lo, hi)
				if not seen_pairs.has(key):
					seen_pairs[key] = true
					adj_pairs.append(key)
	if adj_pairs.is_empty() or d > PALETTE_REF.size():
		return regions.duplicate()
	var dist_mat: Array = []
	for a in range(0, d):
		var row: Array[float] = []
		row.resize(d)
		var ca: Color = PALETTE_REF[a]
		for b in range(0, d):
			var cb: Color = PALETTE_REF[b]
			var rmean: float = (ca.r + cb.r) * 0.5
			var dr: float = ca.r - cb.r
			var dg: float = ca.g - cb.g
			var db: float = ca.b - cb.b
			row[b] = sqrt((2.0 + rmean) * dr * dr + 4.0 * dg * dg + (3.0 - rmean) * db * db)
		dist_mat.append(row)
	var perm: Array[int] = []
	for i in range(0, d):
		perm.append(i)
	var best_score: float = _color_assignment_score(perm, adj_pairs, dist_mat)
	for _pass in range(0, 24):
		var improved: bool = false
		for i in range(0, d):
			for j in range(i + 1, d):
				var tmp: int = int(perm[i])
				perm[i] = perm[j]
				perm[j] = tmp
				var sc: float = _color_assignment_score(perm, adj_pairs, dist_mat)
				if sc > best_score + 0.0001:
					best_score = sc
					improved = true
				else:
					perm[j] = perm[i]
					perm[i] = tmp
		if not improved:
			break
	var out: Array[int] = []
	out.resize(cell_count)
	for i in range(0, cell_count):
		out[i] = perm[regions[i]]
	return out


static func _color_assignment_score(perm: Array[int], adj_pairs: Array[Vector2i], dist_mat: Array) -> float:
	var min_d: float = 999.0
	var second_min_d: float = 999.0
	var sum_inv: float = 0.0
	for pair_var: Vector2i in adj_pairs:
		var pair: Vector2i = pair_var
		var ca: int = int(perm[pair.x])
		var cb: int = int(perm[pair.y])
		var dist: float = float(dist_mat[ca][cb])
		if dist < min_d:
			second_min_d = min_d
			min_d = dist
		elif dist < second_min_d:
			second_min_d = dist
		sum_inv += 1.0 / maxf(0.05, dist * dist)
	return min_d * 100.0 + second_min_d * 15.0 - sum_inv * 0.5
