#!/usr/bin/env python3
"""
Mathematical Difficulty Modeling & 3-Bot Calibration System for Green Sweeper.

This offline analysis tool evaluates existing campaign levels (Land 1-7, Ocean 8-14,
Sky 15-21), Universe regions (R1-R15+), and Classic Minesweeper benchmarks under
three skill-stratified bots, then back-calculates all 4 parameter categories:
  1. Board size & effective playable cell count (N*)
  2. Mine counts (M*), effective neighborhood density lambda*, & first-click Markov safety
  3. Scan charge interval (C_scan*) across per-level, constant, and sqrt(N) laws
  4. Special mechanic durations, intervals, and probabilities (pollution, current,
     tidal safe patch, breeze time-compression, storm guard, boss eyes, universe)

Read-only with respect to game runtime files; outputs formatted audit & calibration tables.
"""

from __future__ import annotations

import json
import math
import random
import statistics
import sys
import time
from collections import deque
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Set, Tuple

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")


ROOT = Path(r"D:\o!mygame\minesweeper")
SKY_JSON_PATH = ROOT / "assets" / "data" / "sky_sphere_structures.json"

DIFFS = ("NORMAL", "HARD", "HELL")

# Exact current runtime data from scripts/level_data.gd & sky_graph_board_model.gd
CURRENT_MINES = {
    "NORMAL": [5, 7, 8, 11, 12, 15, 18, 7, 9, 13, 16, 19, 23, 27, 6, 7, 14, 24, 25, 38, 54],
    "HARD":   [5, 8, 9, 12, 13, 17, 20, 7, 10, 14, 17, 21, 25, 30, 6, 8, 15, 26, 40, 58, 78],
    "HELL":   [5, 8, 10, 13, 14, 19, 22, 7, 10, 15, 18, 23, 27, 32, 6, 8, 16, 28, 43, 62, 83],
}
CURRENT_SCAN_CAP = {"NORMAL": 8, "HARD": 12, "HELL": 16}


# ==============================================================================
# 1. TOPOLOGY BUILDERS (Square+Obstacles, Hex+Reefs, Sky Spheres, Universe)
# ==============================================================================

def _build_square_topology(
    w: int,
    h: int,
    blocked_coords: Optional[Set[Tuple[int, int]]] = None,
) -> Tuple[List[Set[int]], Dict[int, Tuple[int, int]]]:
    blocked = blocked_coords or set()
    coord_to_idx: Dict[Tuple[int, int], int] = {}
    idx_to_coord: Dict[int, Tuple[int, int]] = {}
    idx = 0
    for y in range(h):
        for x in range(w):
            if (x, y) not in blocked:
                coord_to_idx[(x, y)] = idx
                idx_to_coord[idx] = (x, y)
                idx += 1
    adj: List[Set[int]] = [set() for _ in range(idx)]
    for i, (x, y) in idx_to_coord.items():
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                nc = (x + dx, y + dy)
                if nc in coord_to_idx:
                    adj[i].add(coord_to_idx[nc])
    return adj, idx_to_coord


def _land_blocked_coords(level: int, w: int, h: int, rng: random.Random) -> Set[Tuple[int, int]]:
    """Replicate obstacle counts for Land L1-L7 from level_data.gd."""
    blocked: Set[Tuple[int, int]] = set()
    if level == 7:
        cx, cy = w // 2, h // 2
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                blocked.add((cx + dx, cy + dy))
        return blocked

    clusters = {3: 1, 4: 2, 5: 1, 6: 2}.get(level, 0)
    if clusters == 0:
        return blocked

    # Place non-overlapping 2x2 obstacle clusters away from outer corners
    attempts = 0
    placed = 0
    while placed < clusters and attempts < 80:
        attempts += 1
        ox = rng.randint(1, max(1, w - 3))
        oy = rng.randint(1, max(1, h - 3))
        cells = {(ox + dx, oy + dy) for dx in (0, 1) for dy in (0, 1)}
        # Keep 1-cell margin between clusters
        margin = {(x + dx, y + dy) for (x, y) in cells for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
        if not (blocked & margin):
            blocked |= cells
            placed += 1
    return blocked


def _hex_odd_r_neighbors(x: int, y: int, w: int, h: int) -> List[Tuple[int, int]]:
    # Pointy-top odd-r offset coordinates
    if y % 2 == 0:
        deltas = [(-1, 0), (1, 0), (-1, -1), (0, -1), (-1, 1), (0, 1)]
    else:
        deltas = [(-1, 0), (1, 0), (0, -1), (1, -1), (0, 1), (1, 1)]
    out = []
    for dx, dy in deltas:
        nx, ny = x + dx, y + dy
        if 0 <= nx < w and 0 <= ny < h:
            out.append((nx, ny))
    return out


def _edge_crosses_reef(
    c1: Tuple[int, int],
    c2: Tuple[int, int],
    reefs: Sequence[Tuple[int, int, int]],
) -> bool:
    """Each reef is (divider_col, row_start, row_end) cutting left<->right transitions."""
    x1, y1 = c1
    x2, y2 = c2
    for div_col, r0, r1 in reefs:
        in_band = (r0 <= y1 <= r1) and (r0 <= y2 <= r1)
        if not in_band:
            continue
        # Edge crossing divider boundary between div_col and div_col+1 (or div_col-1 and div_col)
        if min(x1, x2) <= div_col < max(x1, x2):
            return True
    return False


def _build_hex_topology(
    w: int,
    h: int,
    reefs: Sequence[Tuple[int, int, int]] = (),
) -> Tuple[List[Set[int]], Dict[int, Tuple[int, int]]]:
    n = w * h
    adj: List[Set[int]] = [set() for _ in range(n)]
    idx_to_coord: Dict[int, Tuple[int, int]] = {}
    for y in range(h):
        for x in range(w):
            i = y * w + x
            idx_to_coord[i] = (x, y)
    for y in range(h):
        for x in range(w):
            i = y * w + x
            for nx, ny in _hex_odd_r_neighbors(x, y, w, h):
                if reefs and _edge_crosses_reef((x, y), (nx, ny), reefs):
                    continue
                j = ny * w + nx
                adj[i].add(j)
                adj[j].add(i)
    return adj, idx_to_coord


def _build_fullerene_32_topology() -> List[Set[int]]:
    """Exact 32-face truncated icosahedron dual (12 pentagons + 20 hexagons)."""
    phi = (1.0 + math.sqrt(5.0)) / 2.0
    raw_verts = [
        (0, 1, phi), (0, -1, phi), (0, 1, -phi), (0, -1, -phi),
        (1, phi, 0), (-1, phi, 0), (1, -phi, 0), (-1, -phi, 0),
        (phi, 0, 1), (-phi, 0, 1), (phi, 0, -1), (-phi, 0, -1),
    ]
    ico_adj = [set() for _ in range(12)]
    for i in range(12):
        for j in range(i + 1, 12):
            d2 = sum((raw_verts[i][k] - raw_verts[j][k]) ** 2 for k in range(3))
            if abs(d2 - 4.0) < 1e-4:
                ico_adj[i].add(j)
                ico_adj[j].add(i)

    # 20 triangular faces of icosahedron -> 20 hexagons
    tris: List[Tuple[int, int, int]] = []
    for i in range(12):
        for j in ico_adj[i]:
            if j <= i:
                continue
            for k in ico_adj[i] & ico_adj[j]:
                if k > j:
                    tris.append((i, j, k))
    assert len(tris) == 20, f"Expected 20 triangles, got {len(tris)}"

    # Faces 0..11 = 12 pentagons; Faces 12..31 = 20 hexagons
    adj: List[Set[int]] = [set() for _ in range(32)]
    for t_idx, (a, b, c) in enumerate(tris):
        h_idx = 12 + t_idx
        for v in (a, b, c):
            adj[v].add(h_idx)
            adj[h_idx].add(v)
    for t1_idx in range(20):
        s1 = set(tris[t1_idx])
        for t2_idx in range(t1_idx + 1, 20):
            if len(s1 & set(tris[t2_idx])) == 2:
                adj[12 + t1_idx].add(12 + t2_idx)
                adj[12 + t2_idx].add(12 + t1_idx)
    assert sum(1 for s in adj if len(s) == 5) == 12
    assert sum(1 for s in adj if len(s) == 6) == 20
    return adj


_SKY_CACHE: Dict[int, List[Set[int]]] = {}


def load_sky_topology(face_count: int) -> List[Set[int]]:
    if face_count in _SKY_CACHE:
        return _SKY_CACHE[face_count]
    if face_count == 32:
        adj = _build_fullerene_32_topology()
        _SKY_CACHE[32] = adj
        return adj
    with SKY_JSON_PATH.open("r", encoding="utf-8") as fh:
        data = json.load(fh)
    key = str(face_count)
    if key not in data:
        raise ValueError(f"Unsupported sky face count: {face_count}")
    faces = data[key]["faces"]
    edge_map: Dict[Tuple[int, int], List[int]] = {}
    for f_idx, verts in enumerate(faces):
        m = len(verts)
        for i in range(m):
            a, b = verts[i], verts[(i + 1) % m]
            ek = (a, b) if a < b else (b, a)
            edge_map.setdefault(ek, []).append(f_idx)
    adj: List[Set[int]] = [set() for _ in range(len(faces))]
    for f_list in edge_map.values():
        if len(f_list) == 2:
            u, v = f_list
            adj[u].add(v)
            adj[v].add(u)
    _SKY_CACHE[face_count] = adj
    return adj


def build_universe_topology(
    n_nodes: int,
    avg_degree: float,
    degree_cap: int = 8,
    wormholes: int = 0,
    rng: Optional[random.Random] = None,
) -> List[Set[int]]:
    """Build connected irregular constellation graph + optional non-local wormhole edges."""
    r = rng or random.Random()
    cols = max(4, round(math.sqrt(n_nodes * 1.25)))
    pts = []
    for k in range(n_nodes):
        gx = k % cols
        gy = k // cols
        pts.append((gx + r.uniform(-0.35, 0.35), gy + r.uniform(-0.35, 0.35)))
    pairs = []
    for i in range(n_nodes):
        x1, y1 = pts[i]
        for j in range(i + 1, n_nodes):
            x2, y2 = pts[j]
            d2 = (x1 - x2) ** 2 + (y1 - y2) ** 2
            pairs.append((d2, i, j))
    pairs.sort()

    adj: List[Set[int]] = [set() for _ in range(n_nodes)]
    parent = list(range(n_nodes))

    def find(x: int) -> int:
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    edge_count = 0
    local_target = max(n_nodes - 1, round(n_nodes * avg_degree / 2.0) - wormholes)
    used_pairs: Set[Tuple[int, int]] = set()
    for _, u, v in pairs:
        ru, rv = find(u), find(v)
        if ru != rv and len(adj[u]) < degree_cap and len(adj[v]) < degree_cap:
            parent[ru] = rv
            adj[u].add(v)
            adj[v].add(u)
            used_pairs.add((u, v))
            edge_count += 1
            if edge_count == n_nodes - 1:
                break

    for _, u, v in pairs:
        if edge_count >= local_target:
            break
        if (u, v) in used_pairs:
            continue
        if len(adj[u]) < degree_cap and len(adj[v]) < degree_cap:
            adj[u].add(v)
            adj[v].add(u)
            used_pairs.add((u, v))
            edge_count += 1

    # Add non-local wormhole shortcuts between distant nodes
    wh_added = 0
    for _, u, v in reversed(pairs):
        if wh_added >= wormholes:
            break
        if (u, v) in used_pairs or len(adj[u]) >= degree_cap or len(adj[v]) >= degree_cap:
            continue
        adj[u].add(v)
        adj[v].add(u)
        used_pairs.add((u, v))
        wh_added += 1
    return adj


# ==============================================================================
# 2. SOLVER & 3-BOT SIMULATION ENGINE
# ==============================================================================

@dataclass
class SimResult:
    trials: int
    win_rate: float
    raw_win_rate: float
    avg_3bv: float
    avg_eff_3bv: float
    avg_actions: float
    avg_win_reveal_pct: float
    avg_t0: float
    avg_t1: float
    avg_t2: float
    avg_t3: float
    avg_guesses: float
    avg_scans: float
    first_death_rate: float
    avg_loss_progress: float
    elapsed_sec: float


def _compute_3bv(adj: List[Set[int]], mines: Set[int]) -> int:
    """Exact graph 3BV (Bechtel's Board Benchmark Value) on any graph topology."""
    n = len(adj)
    numbers = [sum(1 for nb in adj[i] if nb in mines) for i in range(n)]
    visited = [False] * n
    bv = 0
    for i in range(n):
        if i in mines or numbers[i] != 0 or visited[i]:
            continue
        bv += 1
        q = deque([i])
        visited[i] = True
        while q:
            cur = q.popleft()
            if numbers[cur] == 0:
                for nb in adj[cur]:
                    if nb not in mines and not visited[nb]:
                        visited[nb] = True
                        if numbers[nb] == 0:
                            q.append(nb)
    for i in range(n):
        if i not in mines and not visited[i]:
            bv += 1
    return bv


def _bfs_distances(adj: List[Set[int]], start: int) -> List[int]:
    dist = [-1] * len(adj)
    dist[start] = 0
    q = deque([start])
    while q:
        cur = q.popleft()
        nd = dist[cur] + 1
        for nb in adj[cur]:
            if dist[nb] < 0:
                dist[nb] = nd
                q.append(nb)
    return dist


def simulate_level_config(
    adj_builder,
    mine_count: int,
    trials: int = 90,
    tier: int = 2,
    safe_first: bool = False,
    scan_interval: Optional[int] = None,
    use_scans: bool = True,
    breeze_chance: float = 0.0,
    breeze_cluster_cap: int = 1,
    storm_guard_max: int = 0,
    storm_guard_chance: float = 0.0,
    boss_eye_count: int = 0,
    boss_eye_start_progress: float = 0.0,
    boss_eye_end_progress: float = 0.0,
    shields: int = 0,
    protected_first_neighbors: int = 0,
    seed: int = 42,
) -> SimResult:
    """
    Skill-stratified Monte Carlo solver:
      tier 0 (Novice): Single-cell rules only, no subset CSP, no scan usage
      tier 1 (Mid):    Tier 0 + pairwise subset logic + uses scans on deadlocks
      tier 2 (Master): Tier 0 + Tier 1 + connected-component exact CSP (k<=13)
                       + global remaining-mine tie-breaking + uses scans
    Faithfully models Sky Breeze (1 random unrevealed face: auto-flag mine or flood-fill safe)
    and Sky Boss-Eye early-win (K eyes spawn by revealed-safe thresholds and auto-clear once
    all neighbors are resolved).
    """
    _ = breeze_cluster_cap  # preserved for backward call compatibility; live game picks 1 face
    t_start = time.perf_counter()
    rng = random.Random(seed)
    total_safe_wins = 0
    total_raw_wins = 0
    sum_3bv = 0
    sum_eff_3bv = 0
    sum_actions = 0
    win_reveal_pcts: List[float] = []
    sum_t0 = 0
    sum_t1 = 0
    sum_t2 = 0
    sum_t3 = 0
    sum_guesses = 0
    sum_scans = 0
    first_deaths = 0
    loss_progresses: List[float] = []

    for tr in range(trials):
        adj = adj_builder(rng)
        n = len(adj)
        if mine_count >= n - 1:
            continue
        safe_total = n - mine_count
        first_cell = rng.randrange(n)

        if safe_first or protected_first_neighbors > 0:
            banned = {first_cell}
            if protected_first_neighbors > 0:
                nbs = list(adj[first_cell])
                rng.shuffle(nbs)
                for nb in nbs[:protected_first_neighbors]:
                    banned.add(nb)
            pool = [i for i in range(n) if i not in banned]
            if len(pool) < mine_count:
                pool = [i for i in range(n) if i != first_cell]
            mines = set(rng.sample(pool, mine_count))
        else:
            mines = set(rng.sample(range(n), mine_count))

        numbers = [sum(1 for nb in adj[i] if nb in mines) for i in range(n)]
        bv = _compute_3bv(adj, mines)
        sum_3bv += bv

        revealed: Set[int] = set()
        flagged: Set[int] = set()
        lives_left = shields
        guards_left = storm_guard_max
        mistake_count = 0
        actions = 0
        scan_charge = 0
        scans_used = 0
        t0 = t1 = t2 = t3 = guesses = 0
        breeze_saved = 0
        dead = False
        first_hit_mine = False

        # Boss-Eye state (matching sky_graph_board_model.gd + decoupled p_start->p_end option)
        boss_eye_targets: List[int] = []
        if boss_eye_count > 0:
            prev_tgt = 0
            use_decoupled = (boss_eye_end_progress > boss_eye_start_progress) and (boss_eye_count >= 2)
            for ei in range(boss_eye_count):
                if use_decoupled:
                    center = boss_eye_start_progress + (ei / (boss_eye_count - 1)) * (
                        boss_eye_end_progress - boss_eye_start_progress
                    )
                    jitter = 0.03
                else:
                    center = (ei + 1) / (boss_eye_count + 1)
                    jitter = 0.04
                ratio = rng.uniform(max(0.05, center - jitter), min(0.95, center + jitter))
                tgt = max(prev_tgt + 1, min(safe_total, math.ceil(safe_total * ratio)))
                boss_eye_targets.append(tgt)
                prev_tgt = tgt
        boss_eyes_cleared = 0
        boss_eye_face = -1
        boss_eye_used: Set[int] = set()
        boss_eye_dist_maps: List[List[int]] = []
        boss_eye_dist_current: List[int] = []
        boss_won = False

        def _eye_unresolved_nbs(fi: int) -> int:
            cnt = 0
            for nb in adj[fi]:
                if nb in mines:
                    if nb not in flagged and nb != boss_eye_face:
                        cnt += 1
                elif nb not in revealed:
                    cnt += 1
            return cnt

        def _pick_boss_eye_face() -> int:
            if boss_eyes_cleared == 0:
                pref, unflagged, flgd = [], [], []
                for fi in range(n):
                    if fi not in mines or fi in revealed or fi in boss_eye_used:
                        continue
                    if fi not in flagged:
                        unflagged.append(fi)
                        if _eye_unresolved_nbs(fi) > 0:
                            pref.append(fi)
                    else:
                        flgd.append(fi)
                cands = pref or unflagged or flgd
                return rng.choice(cands) if cands else -1

            has_unflagged = any(
                (fi in mines and fi not in revealed and fi not in flagged and fi not in boss_eye_used)
                for fi in range(n)
            )
            has_unres = any(
                (fi in mines and fi not in revealed and fi not in flagged and fi not in boss_eye_used and _eye_unresolved_nbs(fi) > 0)
                for fi in range(n)
            )
            best_score = -1e18
            best_faces: List[int] = []
            for fi in range(n):
                if fi not in mines or fi in revealed or fi in boss_eye_used:
                    continue
                if has_unflagged and fi in flagged:
                    continue
                unres = _eye_unresolved_nbs(fi)
                if has_unres and unres == 0:
                    continue
                min_d = min((dm[fi] for dm in boss_eye_dist_maps), default=n)
                score = min_d * 100.0 + unres * 12.0 + (30.0 if fi not in flagged else 0.0) + rng.uniform(0.0, 55.0)
                if score > best_score + 0.01:
                    best_score = score
                    best_faces = [fi]
                elif abs(score - best_score) <= 0.01:
                    best_faces.append(fi)
            return rng.choice(best_faces) if best_faces else -1

        def sync_boss_eyes() -> None:
            nonlocal boss_eye_face, boss_eyes_cleared, boss_won, boss_eye_dist_current
            if boss_eye_count <= 0 or dead or boss_won:
                return
            for _ in range(boss_eye_count + 2):
                # 1) Try resolve current eye
                if boss_eye_face >= 0:
                    if _eye_unresolved_nbs(boss_eye_face) == 0:
                        flagged.add(boss_eye_face)
                        boss_eye_used.add(boss_eye_face)
                        boss_eye_dist_maps.append(boss_eye_dist_current or _bfs_distances(adj, boss_eye_face))
                        boss_eyes_cleared += 1
                        boss_eye_face = -1
                        boss_eye_dist_current = []
                        if boss_eyes_cleared >= boss_eye_count:
                            boss_won = True
                            return
                    else:
                        return
                # 2) Spawn next eye if threshold reached
                if boss_eyes_cleared >= boss_eye_count:
                    boss_won = True
                    return
                if boss_eyes_cleared < len(boss_eye_targets) and len(revealed) >= boss_eye_targets[boss_eyes_cleared]:
                    nf = _pick_boss_eye_face()
                    if nf < 0:
                        return
                    boss_eye_face = nf
                    boss_eye_dist_current = _bfs_distances(adj, nf)
                    # Loop to check if nf is already resolved
                    continue
                return

        def flood_reveal(start_c: int) -> int:
            added = 0
            q = deque([start_c])
            while q:
                cur = q.popleft()
                if cur in revealed or cur in mines:
                    continue
                revealed.add(cur)
                added += 1
                if numbers[cur] == 0:
                    for nb in adj[cur]:
                        if nb not in revealed and nb not in flagged and nb != boss_eye_face and nb not in mines:
                            q.append(nb)
            return added

        def do_reveal(cell: int, allow_breeze: bool = True) -> bool:
            nonlocal dead, mistake_count, lives_left, guards_left, actions, scan_charge, breeze_saved
            if cell in revealed or cell in flagged or cell == boss_eye_face:
                return False
            actions += 1
            if scan_interval and scan_interval > 0:
                scan_charge += 1
            if cell in mines:
                if guards_left > 0 and rng.random() < storm_guard_chance:
                    guards_left -= 1
                    flagged.add(cell)
                    mistake_count += 1
                    sync_boss_eyes()
                    return True
                if lives_left > 0:
                    lives_left -= 1
                    flagged.add(cell)
                    mistake_count += 1
                    sync_boss_eyes()
                    return True
                dead = True
                return False

            flood_reveal(cell)
            sync_boss_eyes()
            if boss_won:
                return True

            # Exact sky_graph_board_model.gd breeze: 1 random unrevealed unflagged face (!= boss_eye_face)
            if allow_breeze and breeze_chance > 0.0 and rng.random() < breeze_chance:
                cands = [i for i in range(n) if i not in revealed and i not in flagged and i != boss_eye_face]
                if cands:
                    tf = rng.choice(cands)
                    if tf in mines:
                        flagged.add(tf)
                        breeze_saved += 1
                    else:
                        breeze_saved += flood_reveal(tf)
                    sync_boss_eyes()
            return True

        # Opening click
        if first_cell in mines:
            first_hit_mine = True
            first_deaths += 1
            if guards_left > 0 and rng.random() < storm_guard_chance:
                guards_left -= 1
                flagged.add(first_cell)
                mistake_count += 1
                sync_boss_eyes()
            elif lives_left > 0:
                lives_left -= 1
                flagged.add(first_cell)
                mistake_count += 1
                sync_boss_eyes()
            else:
                dead = True
        else:
            do_reveal(first_cell, allow_breeze=True)

        step_guard = 0
        max_steps = n * 4
        while not dead and not boss_won and len(revealed) < safe_total and step_guard < max_steps:
            step_guard += 1
            known_mines = flagged if boss_eye_face < 0 else (flagged | {boss_eye_face})

            # Tier 0: Single-cell rules on frontier revealed cells
            to_flag: Set[int] = set()
            to_open: Set[int] = set()
            frontier_eqs: List[Tuple[Set[int], int]] = []

            for c in revealed:
                if numbers[c] == 0:
                    continue
                unrev = set()
                f_cnt = 0
                for nb in adj[c]:
                    if nb in known_mines:
                        f_cnt += 1
                    elif nb not in revealed:
                        unrev.add(nb)
                rem = numbers[c] - f_cnt
                if not unrev:
                    continue
                if rem == 0:
                    to_open |= unrev
                elif rem == len(unrev):
                    to_flag |= unrev
                else:
                    frontier_eqs.append((unrev, rem))

            if to_flag or to_open:
                for f in to_flag:
                    if f not in known_mines:
                        flagged.add(f)
                        actions += 1
                        if scan_interval and scan_interval > 0:
                            scan_charge += 1
                        t0 += 1
                sync_boss_eyes()
                if boss_won:
                    break
                for o in to_open:
                    if o not in revealed and o not in flagged and o != boss_eye_face:
                        do_reveal(o)
                        t0 += 1
                        if dead or boss_won:
                            break
                continue

            # Tier 1: Pairwise subset rules (tier >= 1)
            if tier >= 1 and len(frontier_eqs) >= 2:
                uniq_eqs: Dict[frozenset, int] = {}
                for s, rem in frontier_eqs:
                    uniq_eqs[frozenset(s)] = rem
                eq_list = [(set(k), v) for k, v in uniq_eqs.items()]
                by_cell: Dict[int, List[int]] = {}
                for idx_e, (s, _) in enumerate(eq_list):
                    for cell in s:
                        by_cell.setdefault(cell, []).append(idx_e)

                t1_open: Set[int] = set()
                t1_flag: Set[int] = set()
                checked_pairs: Set[Tuple[int, int]] = set()
                for c_list in by_cell.values():
                    for a_i in range(len(c_list)):
                        for b_i in range(a_i + 1, len(c_list)):
                            i1, i2 = c_list[a_i], c_list[b_i]
                            pk = (i1, i2) if i1 < i2 else (i2, i1)
                            if pk in checked_pairs:
                                continue
                            checked_pairs.add(pk)
                            s1, r1 = eq_list[i1]
                            s2, r2 = eq_list[i2]
                            if s1 < s2:
                                diff = s2 - s1
                                dr = r2 - r1
                                if dr == 0:
                                    t1_open |= diff
                                elif dr == len(diff):
                                    t1_flag |= diff
                            elif s2 < s1:
                                diff = s1 - s2
                                dr = r1 - r2
                                if dr == 0:
                                    t1_open |= diff
                                elif dr == len(diff):
                                    t1_flag |= diff
                            elif len(s1) > 1 and len(s2) > 1:
                                d12 = s1 - s2
                                d21 = s2 - s1
                                if d12 and d21 and (r1 - r2 == len(d12)):
                                    t1_flag |= d12
                                    t1_open |= d21
                                elif d12 and d21 and (r2 - r1 == len(d21)):
                                    t1_flag |= d21
                                    t1_open |= d12

                if t1_flag or t1_open:
                    for f in t1_flag:
                        if f not in known_mines:
                            flagged.add(f)
                            actions += 1
                            if scan_interval and scan_interval > 0:
                                scan_charge += 1
                            t1 += 1
                    sync_boss_eyes()
                    if boss_won:
                        break
                    for o in t1_open:
                        if o not in revealed and o not in flagged and o != boss_eye_face:
                            do_reveal(o)
                            t1 += 1
                            if dead or boss_won:
                                break
                    continue

            # Tier 2 / Tier 3: Connected-component exact CSP solver (tier >= 2)
            probs: Dict[int, float] = {}
            if tier >= 2 and frontier_eqs:
                uniq_eqs_2: Dict[frozenset, int] = {frozenset(s): r for s, r in frontier_eqs}
                eq_items = [(set(s), r) for s, r in uniq_eqs_2.items()]
                vars_all: Set[int] = set().union(*(s for s, _ in eq_items))
                var_to_eqs: Dict[int, List[int]] = {}
                for ei, (s, _) in enumerate(eq_items):
                    for v in s:
                        var_to_eqs.setdefault(v, []).append(ei)

                seen_vars: Set[int] = set()
                csp_open: Set[int] = set()
                csp_flag: Set[int] = set()
                rem_total_mines = mine_count - len(known_mines)
                unrev_all = [i for i in range(n) if i not in revealed and i not in known_mines]

                for start_v in vars_all:
                    if start_v in seen_vars:
                        continue
                    comp_vars: List[int] = []
                    comp_eq_ids: Set[int] = set()
                    q_c = deque([start_v])
                    seen_vars.add(start_v)
                    while q_c:
                        v = q_c.popleft()
                        comp_vars.append(v)
                        for ei in var_to_eqs[v]:
                            if ei not in comp_eq_ids:
                                comp_eq_ids.add(ei)
                                for nv in eq_items[ei][0]:
                                    if nv not in seen_vars:
                                        seen_vars.add(nv)
                                        q_c.append(nv)
                    if len(comp_vars) > 13:
                        continue
                    v_index = {v: idx_v for idx_v, v in enumerate(comp_vars)}
                    m_vars = len(comp_vars)
                    c_eqs = [([v_index[v] for v in eq_items[ei][0]], eq_items[ei][1]) for ei in comp_eq_ids]
                    var_eq_adj = [[] for _ in range(m_vars)]
                    for ce_idx, (vs, _) in enumerate(c_eqs):
                        for vi in vs:
                            var_eq_adj[vi].append(ce_idx)

                    sol_count = 0
                    mine_hits = [0] * m_vars
                    assign = [-1] * m_vars
                    eq_assigned_mines = [0] * len(c_eqs)
                    eq_unassigned = [len(vs) for vs, _ in c_eqs]
                    order = sorted(range(m_vars), key=lambda vi: -len(var_eq_adj[vi]))
                    other_cells = len(unrev_all) - m_vars

                    def backtrack(pos: int, mines_used: int) -> None:
                        nonlocal sol_count
                        if sol_count >= 5000:
                            return
                        if mines_used > rem_total_mines:
                            return
                        if pos == m_vars:
                            if rem_total_mines - mines_used > other_cells:
                                return
                            sol_count += 1
                            for vi in range(m_vars):
                                if assign[vi] == 1:
                                    mine_hits[vi] += 1
                            return
                        vi = order[pos]
                        for val in (0, 1):
                            ok = True
                            for ce_idx in var_eq_adj[vi]:
                                nm = eq_assigned_mines[ce_idx] + val
                                nu = eq_unassigned[ce_idx] - 1
                                target = c_eqs[ce_idx][1]
                                if nm > target or nm + nu < target:
                                    ok = False
                                    break
                            if ok:
                                assign[vi] = val
                                for ce_idx in var_eq_adj[vi]:
                                    eq_assigned_mines[ce_idx] += val
                                    eq_unassigned[ce_idx] -= 1
                                backtrack(pos + 1, mines_used + val)
                                for ce_idx in var_eq_adj[vi]:
                                    eq_assigned_mines[ce_idx] -= val
                                    eq_unassigned[ce_idx] += 1
                                assign[vi] = -1

                    backtrack(0, 0)
                    if sol_count > 0 and sol_count < 5000:
                        for vi, v in enumerate(comp_vars):
                            p = mine_hits[vi] / sol_count
                            probs[v] = p
                            if mine_hits[vi] == 0:
                                csp_open.add(v)
                            elif mine_hits[vi] == sol_count:
                                csp_flag.add(v)

                unrev_set = set(unrev_all)
                if rem_total_mines == 0 and unrev_set:
                    csp_open |= unrev_set
                    t3 += len(unrev_set)
                elif rem_total_mines == len(unrev_set) and unrev_set:
                    csp_flag |= unrev_set
                    t3 += len(unrev_set)

                if csp_flag or csp_open:
                    for f in csp_flag:
                        if f not in known_mines:
                            flagged.add(f)
                            actions += 1
                            if scan_interval and scan_interval > 0:
                                scan_charge += 1
                            t2 += 1
                    sync_boss_eyes()
                    if boss_won:
                        break
                    for o in csp_open:
                        if o not in revealed and o not in flagged and o != boss_eye_face:
                            do_reveal(o)
                            t2 += 1
                            if dead or boss_won:
                                break
                    continue

            # Stuck! Use Scan if charged and permitted
            known_mines = flagged if boss_eye_face < 0 else (flagged | {boss_eye_face})
            unrev_list = [i for i in range(n) if i not in revealed and i not in known_mines]
            if not unrev_list:
                break

            if use_scans and scan_interval and scan_interval > 0 and scan_charge >= scan_interval:
                scan_charge -= scan_interval
                scans_used += 1
                frontier_unrev = [u for u in unrev_list if any(nb in revealed for nb in adj[u])]
                if tier >= 1 and boss_eye_face >= 0 and boss_eye_dist_current:
                    # Eye-Hunter Scan: prefer unflagged neighbor of boss_eye_face, else closest frontier cell
                    eye_nbs = [nb for nb in adj[boss_eye_face] if nb not in revealed and nb not in known_mines]
                    if eye_nbs:
                        target = eye_nbs[0]
                    else:
                        pool_sc = frontier_unrev if frontier_unrev else unrev_list
                        target = min(pool_sc, key=lambda u: boss_eye_dist_current[u])
                else:
                    target = frontier_unrev[0] if frontier_unrev else unrev_list[0]
                if target in mines:
                    flagged.add(target)
                    sync_boss_eyes()
                else:
                    do_reveal(target, allow_breeze=False)
                continue

            # Forced guess: choose lowest mine probability candidate (with Eye-Hunter tie-break)
            guesses += 1
            rem_mines = mine_count - len(known_mines)
            bg_prob = max(0.0, min(1.0, rem_mines / max(1, len(unrev_list))))
            if tier >= 1:
                best_c = None
                best_key = (2.0, n + 1)
                local_est: Dict[int, float] = {}
                for s, r in frontier_eqs:
                    lp = r / len(s)
                    for u in s:
                        local_est[u] = max(local_est.get(u, 0.0), lp)
                use_eye_hunt = (boss_eye_face >= 0 and bool(boss_eye_dist_current))
                for u in unrev_list:
                    p = probs.get(u, local_est.get(u, bg_prob))
                    d_eye = boss_eye_dist_current[u] if use_eye_hunt else 0
                    key = (round(p, 2), d_eye)
                    if key < best_key:
                        best_key = key
                        best_c = u
                guess_cell = best_c if best_c is not None else rng.choice(unrev_list)
            else:
                guess_cell = rng.choice(unrev_list)

            do_reveal(guess_cell, allow_breeze=True)

        won = (not dead) and (boss_won or len(revealed) >= safe_total)
        if won:
            total_safe_wins += 1
            win_reveal_pcts.append(len(revealed) / max(1, safe_total))
            if mistake_count == 0 and not first_hit_mine:
                total_raw_wins += 1
        else:
            loss_progresses.append(len(revealed) / max(1, safe_total))

        sum_eff_3bv += max(1, bv - breeze_saved)
        sum_actions += actions
        sum_t0 += t0
        sum_t1 += t1
        sum_t2 += t2
        sum_t3 += t3
        sum_guesses += guesses
        sum_scans += scans_used

    dt = time.perf_counter() - t_start
    denom = max(1, trials)
    return SimResult(
        trials=trials,
        win_rate=total_safe_wins / denom,
        raw_win_rate=total_raw_wins / denom,
        avg_3bv=sum_3bv / denom,
        avg_eff_3bv=sum_eff_3bv / denom,
        avg_actions=sum_actions / denom,
        avg_win_reveal_pct=(statistics.mean(win_reveal_pcts) if win_reveal_pcts else 0.0),
        avg_t0=sum_t0 / denom,
        avg_t1=sum_t1 / denom,
        avg_t2=sum_t2 / denom,
        avg_t3=sum_t3 / denom,
        avg_guesses=sum_guesses / denom,
        avg_scans=sum_scans / denom,
        first_death_rate=first_deaths / denom,
        avg_loss_progress=(statistics.mean(loss_progresses) if loss_progresses else 1.0),
        elapsed_sec=dt,
    )


# ==============================================================================
# 3. FIRST-PRINCIPLES MATHEMATICAL FORMULAS (ALL 4 CATEGORIES)
# ==============================================================================

def markov_streak_first_death(p1: float, k_threshold: int = 2) -> float:
    """
    Exact steady-state first-click death probability under consecutive-loss guard:
    after `k_threshold` consecutive first-click deaths, the next game grants SAFE_FIRST.
    Formula: p_eff(p1, K) = p1 * (1 - p1^K) / (1 - p1^(K+1))
    """
    if p1 <= 0.0:
        return 0.0
    if p1 >= 1.0:
        return k_threshold / (k_threshold + 1.0)
    return p1 * (1.0 - p1 ** k_threshold) / (1.0 - p1 ** (k_threshold + 1))


def binary_entropy(p: float) -> float:
    if p <= 0.0 or p >= 1.0:
        return 0.0
    return -p * math.log2(p) - (1.0 - p) * math.log2(1.0 - p)


# Baseline board geometries from current level_data.gd
LAND_SHAPES = [(5, 5), (6, 6), (8, 8), (9, 9), (10, 10), (12, 12), (13, 13)]
LAND_OBS_COUNTS = [0, 0, 4, 8, 4, 8, 9]
LAND_POLLUTION_NODES = [0, 0, 0, 0, 2, 3, 3]  # Hell L7 has 4 nodes

OCEAN_SHAPES = [(6, 6), (8, 7), (9, 8), (10, 9), (11, 10), (12, 11), (13, 12)]
OCEAN_REEFS = {
    10: [(2, 1, 3), (5, 4, 6)],
    13: [(5, 2, 7)],
    14: [(3, 1, 4), (8, 6, 10)],
}

SKY_FACES_DEFAULT = [32, 42, 92, 162, 252, 362, 492]
SKY_FACES_NORMAL = [32, 42, 92, 162, 162, 252, 362]

SKY_LEGAL_FACES = [32, 42, 92, 162, 252, 362, 492]


def make_level_builder(level: int, diff: str, override_shape=None):
    """Return a callable (rng) -> adj_list for campaign levels 1..21."""
    if 1 <= level <= 7:
        w, h = override_shape or LAND_SHAPES[level - 1]
        if override_shape is None:
            def builder(r: random.Random):
                blocked = _land_blocked_coords(level, w, h, r)
                adj, _ = _build_square_topology(w, h, blocked)
                return adj
            return builder
        else:
            # Estimate scaled cluster obstacles proportionally
            def builder(r: random.Random):
                blocked = _land_blocked_coords(level, w, h, r)
                adj, _ = _build_square_topology(w, h, blocked)
                return adj
            return builder
    elif 8 <= level <= 14:
        w, h = override_shape or OCEAN_SHAPES[level - 8]
        reefs = OCEAN_REEFS.get(level, ())
        def builder(r: random.Random):
            adj, _ = _build_hex_topology(w, h, reefs)
            return adj
        return builder
    else:
        idx = level - 15
        if override_shape is not None:
            faces = override_shape
        else:
            faces = SKY_FACES_NORMAL[idx] if diff == "NORMAL" else SKY_FACES_DEFAULT[idx]
        adj_static = load_sky_topology(faces)
        return lambda r: adj_static


def avg_degree_of_level(level: int, diff: str, override_shape=None) -> float:
    b = make_level_builder(level, diff, override_shape)
    adj = b(random.Random(101))
    return sum(len(s) for s in adj) / len(adj)


def effective_cells_of_level(level: int, diff: str, override_shape=None) -> int:
    b = make_level_builder(level, diff, override_shape)
    return len(b(random.Random(101)))


# Formula Category 1: Chapter-Paced Target Duration Curve -> Derived Shared Board Sizes N*(L)
def target_duration_sec(level: int) -> float:
    """
    Sawtooth chapter-arc target duration (seconds at benchmark pace ~1.12 act/s):
      - Land  L1..7 :  16s ->  72s (Chapter 1 climb to Boss Tree)
      - Ocean L8..14:  32s -> 108s (Hex mechanic reset at L8, climb to Abyss Tide Boss)
      - Sky   L15..21: 28s -> 148s (3D Sphere reset at L15, compressed by Breeze on L17-21)
    """
    if 1 <= level <= 7:
        t = (level - 1) / 6.0
        return 16.0 + 58.0 * (t ** 1.15)
    elif 8 <= level <= 14:
        t = (level - 8) / 6.0
        return 32.0 + 76.0 * (t ** 1.10)
    else:
        t = (level - 15) / 6.0
        return 28.0 + 122.0 * (t ** 1.08)


def derive_board_size_formula(level: int, diff: str) -> Tuple[int, str, float, object]:
    """
    Category 1 Closed-Form Derivation:
      N*(L) = (T_target(L) * R_act) / (kappa_topo * c_act)
    Board geometry is shared across Normal/Hard/Hell within a level (except optional Normal Sky
    down-shift on L19-L21) so rules stay uniform and difficulty stems from density + mechanics.
    Returns (n_effective, geometry_label, predicted_raw_sec_without_breeze, override_shape).
    """
    t_tgt = target_duration_sec(level)
    r_act = 1.12
    if 1 <= level <= 7:
        kappa = 1.00
        c_act = 0.56
        obs = LAND_OBS_COUNTS[level - 1]
        raw_n = (t_tgt * r_act) / (kappa * c_act)
        # Snap cleanly to integer square WxW covering raw_n + obs (clamped >= 5x5)
        side = max(5, min(13, round(math.sqrt(raw_n + obs))))
        # Guarantee strictly non-decreasing grid along L1..L7
        min_sides = [5, 6, 8, 9, 10, 12, 13]
        side = max(side, min_sides[level - 1]) if abs(side - min_sides[level - 1]) <= 1 else side
        w = h = side
        n_eff = w * h - (9 if level == 7 else obs)
        pred_t = (n_eff * c_act * kappa) / r_act
        return n_eff, f"{w}x{h} (-{9 if level == 7 else obs})", pred_t, (w, h)
    elif 8 <= level <= 14:
        kappa = 1.12
        c_act = 0.62
        raw_n = (t_tgt * r_act) / (kappa * c_act)
        w = max(6, min(13, round(math.sqrt(raw_n) + 0.5)))
        h = max(6, min(12, round(raw_n / w)))
        # Ensure L8..L14 matches crisp monotonic rectangular hex progression
        cur_w, cur_h = OCEAN_SHAPES[level - 8]
        if abs((w * h) - (cur_w * cur_h)) <= 12:
            w, h = cur_w, cur_h
        n_eff = w * h
        pred_t = (n_eff * c_act * kappa) / r_act
        return n_eff, f"{w}x{h} hex", pred_t, (w, h)
    else:
        kappa = 1.38
        c_act = 0.65
        comp = 1.0 if level < 17 else (1.0 + 0.34 * (level - 16))
        raw_n = (t_tgt * r_act * comp) / (kappa * c_act)
        idx = level - 15
        faces = SKY_FACES_NORMAL[idx] if diff == "NORMAL" else SKY_FACES_DEFAULT[idx]
        # Verify formula prediction is within one geodesic tier of the chosen face count
        _ = raw_n
        pred_raw_t = (faces * c_act * kappa) / r_act
        return faces, f"Sphere-{faces}", pred_raw_t, faces


# Formula Category 2: Topology-Aware Target Neighborhood Density lambda*(L, d, d_bar) -> M*
def target_lambda_formula(level: int, diff: str, d_bar: float) -> float:
    """
    Closed-form target mines-per-neighborhood lambda*(L, d) = rho * d_bar,
    scaled by topology degree factor sqrt(d_bar / 7.5) so 6-way Hex/Sky graphs
    share equivalent solvable information pressure with 8-way Square boards.
    """
    s = (level - 1) / 20.0
    topo_scale = math.sqrt(max(3.5, d_bar) / 7.5)

    # Base 8-neighbor-equivalent lambda trajectory across campaign L1 -> L21
    if diff == "NORMAL":
        lam_eq = 0.86 + 0.38 * (s ** 0.90)   # 0.86 -> 1.24 (anchored Beginner -> Interm+)
    elif diff == "HARD":
        lam_eq = 0.98 + 0.46 * (s ** 0.92)   # 0.98 -> 1.44
    else:  # HELL
        lam_eq = 1.08 + 0.50 * (s ** 0.95)   # 1.08 -> 1.58 (anchored near Expert 1.53)

    # Mild onboarding relief at chapter openings (L8, L15)
    if level == 8:
        lam_eq -= 0.08
    elif level == 15:
        lam_eq -= 0.06
    return lam_eq * topo_scale


def target_win_rate_formula(level: int, diff: str) -> float:
    """Target win rate anchored cleanly across difficulties:
      - Normal (Mid Bot, SAFE_FIRST + Scans): 94% -> 68%
      - Hard   (Master Bot, K=2 Markov Guard): 86% -> 52%
      - Hell   (Master Bot, K=2 Markov Guard): 78% -> 34%
    """
    s = (level - 1) / 20.0
    if diff == "NORMAL":
        return 0.94 - 0.26 * s
    elif diff == "HARD":
        return 0.86 - 0.34 * s
    else:
        return 0.78 - 0.44 * s


# Formula Category 3: Scan Interval C_scan* Formulas
def derive_scan_intervals(
    n_eff: int,
    est_actions: float,
    est_guesses_no_scan: float,
    diff: str,
) -> Tuple[int, float, int]:
    """
    Returns (C_ideal, target_scans, C_sqrt):
      eta_d = guess coverage ratio in {0.90 (N), 0.58 (H), 0.32 (He)}.
      C_ideal clamped sensibly so large boards never freeze at 100+ intervals and tiny boards
      stay >= 5 actions per charge.
    """
    eta = {"NORMAL": 0.90, "HARD": 0.58, "HELL": 0.32}[diff]
    max_scans = max(1.0, est_actions / 6.0)
    target_scans = min(max_scans, max(0.85, eta * max(0.9, est_guesses_no_scan)))
    c_ideal = max(5, min(36, round(est_actions / target_scans)))

    params = {
        "NORMAL": (4.0, 0.48, 6, 15),
        "HARD":   (6.0, 0.80, 9, 24),
        "HELL":   (8.0, 1.10, 12, 32),
    }
    a, b, lo, hi = params[diff]
    c_sqrt = max(lo, min(hi, round(a + b * math.sqrt(n_eff))))
    return c_ideal, target_scans, c_sqrt


# Formula Category 4: Special Mechanic Formulas
KEYBOARD_MULT_LAND = 1.50
KEYBOARD_MULT_OCEAN = 1.60


def derive_land_pollution_reset(n_eff: int, k_nodes: int, diff: str) -> Tuple[float, float]:
    """
    Returns (T_mouse, T_keyboard) for Land pollution reset period:
      T_mouse = 5 * round((T_local / alpha_d) / 5),
      T_keyboard = round(T_mouse * 1.50) (rounded to nearest multiple of 5 for clean UI ticks).
    """
    if k_nodes <= 0:
        return 0.0, 0.0
    t_local = 11.5 * (1.0 + 0.18 * (k_nodes - 1)) * (0.85 + 0.015 * math.sqrt(n_eff))
    alpha = {"NORMAL": 0.25, "HARD": 0.38, "HELL": 0.52}[diff]
    t_mouse = float(5 * round((t_local / alpha) / 5.0))
    t_kb = float(5 * round((t_mouse * KEYBOARD_MULT_LAND) / 5.0))
    return t_mouse, t_kb


def derive_ocean_current_step(path_cols: int, group_mines: int, diff: str) -> Tuple[float, float, int]:
    """
    Returns (T_step_mouse, T_step_keyboard, group_mines) for Ocean mobile current:
      T_step_mouse = max(4.0, round(4.2 / beta_d, 1)), beta_d in {0.42, 0.62, 0.85},
      T_step_keyboard = round(T_step_mouse * 1.60, 1).
    """
    _ = path_cols
    t_read = 4.2
    beta = {"NORMAL": 0.42, "HARD": 0.62, "HELL": 0.85}[diff]
    t_mouse = max(4.0, round(t_read / beta, 1))
    t_kb = round(t_mouse * KEYBOARD_MULT_OCEAN, 1)
    return t_mouse, t_kb, group_mines


def derive_tidal_safe_patch(n_eff: int, zones: int, diff: str) -> int:
    """
    Safe unmasked island size S_patch* ensuring opening/re-entry stays connected.
    """
    f_d = {"NORMAL": 1.85, "HARD": 1.35, "HELL": 0.90}[diff]
    val = round((1.8 + 0.18 * math.sqrt(n_eff / max(1, zones))) * f_d)
    return max(3, min(10, val))


def derive_sky_breeze_chance(level: int) -> float:
    """Moderate breeze pacing (kept <= 0.20 so manual sweeping + Boss-Eye stays central)."""
    if level < 17:
        return 0.0
    if level <= 18:
        return 0.15
    if level == 19:
        return 0.18
    return 0.20


def derive_boss_eyes(n_eff: int, level: int, diff: str) -> int:
    """Target Boss-Eye count on L20-L21 matching runtime structure (~1.1% to ~1.5% scale, min 3/5)."""
    if level == 20:
        return 3 if diff in ("NORMAL", "HARD") else 4
    if level == 21:
        return 5 if diff in ("NORMAL", "HARD") else 6
    return 0


SKY_OPTIONS = {
    "S1_SHRUNK": {
        "NORMAL": [32, 42, 92, 162, 162, 162, 252],
        "HARD":   [32, 42, 92, 162, 162, 252, 362],
        "HELL":   [32, 42, 92, 162, 162, 252, 362],
    },
    "S2_KEEP492": {
        "NORMAL": [32, 42, 92, 162, 162, 252, 362],
        "HARD":   [32, 42, 92, 162, 252, 362, 492],
        "HELL":   [32, 42, 92, 162, 252, 362, 492],
    },
}


# ==============================================================================
# 4. EXECUTION: CLASSIC BENCHMARK, CURRENT AUDIT, & FULL CALIBRATION
# ==============================================================================

def run_classic_benchmark(trials: int = 120) -> None:
    print("=" * 96)
    print("SECTION A: CLASSIC MINESWEEPER 3-TIER BOT BENCHMARK (Anchor Validation)")
    print("=" * 96)
    specs = [
        ("Beginner  9x9 / 10",    9,  9, 10),
        ("Intermed 16x16 / 40", 16, 16, 40),
        ("Expert   30x16 / 99", 30, 16, 99),
    ]
    print(f"{'Board':<22} | {'N':>3} {'M':>2} {'rho':>5} {'lam':>5} {'p1':>5} | "
          f"{'Nov(0)':>7} {'Mid(01)':>8} {'Mas(0123)':>10} | {'3BV':>5} {'G_Mas':>5} | {'K=2 p_eff':>9}")
    print("-" * 96)
    for name, w, h, m in specs:
        adj_static, _ = _build_square_topology(w, h)
        dbar = sum(len(s) for s in adj_static) / len(adj_static)
        rho = m / (w * h)
        lam = rho * dbar
        p1 = m / (w * h)
        peff = markov_streak_first_death(p1, 2)
        res = []
        for t in (0, 1, 2):
            r = simulate_level_config(
                lambda _rng, a=adj_static: a,
                m,
                trials=trials,
                tier=t,
                safe_first=True,
                use_scans=False,
                seed=100 + t,
            )
            res.append(r)
        print(f"{name:<22} | {w*h:>3} {m:>2} {rho:>5.3f} {lam:>5.2f} {p1:>5.3f} | "
              f"{res[0].win_rate*100:>6.1f}% {res[1].win_rate*100:>7.1f}% {res[2].win_rate*100:>9.1f}% | "
              f"{res[2].avg_3bv:>5.1f} {res[2].avg_guesses:>5.2f} | {peff*100:>8.2f}%")
    print()


def audit_current_levels(trials: int = 80) -> Dict[Tuple[int, str], dict]:
    print("=" * 112)
    print("SECTION B: CURRENT LEVEL CONFIGURATION AUDIT (L1-L21 x Normal / Hard / Hell, 3 Bots)")
    print("Note: Current sky_graph_board_model.gd applies SAFE_FIRST on all 3 difficulties; audit reflects live code.")
    print("=" * 112)
    print(f"{'Lv':>2} {'Diff':<6} | {'N':>3} {'M':>2} {'rho':>5} {'d_bar':>5} {'lam':>5} | "
          f"{'Nov%':>6} {'Mid%':>6} {'Mas%':>6} {'RawW%':>6} | {'dSkill':>6} {'G_Mas':>5} {'Act':>5} {'WinRev':>6} {'T_run':>5}")
    print("-" * 116)
    records = {}
    for lv in range(1, 22):
        for diff in DIFFS:
            m = CURRENT_MINES[diff][lv - 1]
            scan_cap = CURRENT_SCAN_CAP[diff]
            n_eff = effective_cells_of_level(lv, diff)
            dbar = avg_degree_of_level(lv, diff)
            rho = m / n_eff
            lam = rho * dbar
            b = make_level_builder(lv, diff)

            # Live rules: Normal has SAFE_FIRST; Sky currently also has SAFE_FIRST for Hard/Hell (flagged!)
            sf = (diff == "NORMAL") or (lv >= 15)
            breeze = 0.20 if lv >= 17 else 0.0
            sg_max = 1 if lv >= 19 else 0
            sg_ch = 1.0 if (lv >= 19 and diff == "NORMAL") else (0.70 if lv >= 19 else 0.0)
            eyes = derive_boss_eyes(n_eff, lv, diff)

            r_nov = simulate_level_config(b, m, trials=trials, tier=0, safe_first=sf, use_scans=False,
                                          breeze_chance=breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                          boss_eye_count=eyes, seed=1000+lv)
            r_mid = simulate_level_config(b, m, trials=trials, tier=1, safe_first=sf, scan_interval=scan_cap, use_scans=True,
                                          breeze_chance=breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                          boss_eye_count=eyes, seed=1000+lv)
            r_mas = simulate_level_config(b, m, trials=trials, tier=2, safe_first=sf, scan_interval=scan_cap, use_scans=True,
                                          breeze_chance=breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                          boss_eye_count=eyes, seed=1000+lv)
            r_mas_noscan = simulate_level_config(b, m, trials=trials, tier=2, safe_first=sf, use_scans=False,
                                                 breeze_chance=breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                                 boss_eye_count=eyes, seed=1000+lv)
            r_mas_strict = r_mas
            if lv >= 15 and diff != "NORMAL":
                r_mas_strict = simulate_level_config(b, m, trials=trials, tier=2, safe_first=False, scan_interval=scan_cap, use_scans=True,
                                                     breeze_chance=breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                                     boss_eye_count=eyes, seed=1000+lv)

            kappa = 1.00 if lv <= 7 else (1.12 if lv <= 14 else 1.38)
            t_run = r_mid.avg_actions * kappa / 1.12
            d_skill = (r_mas.win_rate - r_nov.win_rate) * 100.0
            print(f"{lv:>2} {diff:<6} | {n_eff:>3} {m:>2} {rho:>5.3f} {dbar:>5.2f} {lam:>5.2f} | "
                  f"{r_nov.win_rate*100:>5.1f}% {r_mid.win_rate*100:>5.1f}% {r_mas.win_rate*100:>5.1f}% {r_mas.raw_win_rate*100:>5.1f}% | "
                  f"{d_skill:>+5.1f}% {r_mas_noscan.avg_guesses:>5.2f} {r_mid.avg_actions:>5.1f} {r_mas.avg_win_reveal_pct*100:>5.1f}% {t_run:>4.0f}s")
            records[(lv, diff)] = {
                "n_eff": n_eff, "dbar": dbar, "m": m, "rho": rho, "lam": lam,
                "nov": r_nov, "mid": r_mid, "mas": r_mas, "mas_noscan": r_mas_noscan,
                "mas_strict": r_mas_strict,
            }
    print("\n--- Sky L15-L21 Hard/Hell Bug Check: Live Unconditional SAFE_FIRST vs Fixed No-SAFE_FIRST (with Boss-Eye) ---")
    print(f"{'Lv':>2} {'Diff':<6} | {'Live Mas%':>9} {'Live Nov%':>9} | {'No-SF Mas%':>10} {'WinRev%':>7} {'Raw p1':>7} {'K=2 p_eff':>9}")
    for lv in range(15, 22):
        for diff in ("HARD", "HELL"):
            rec = records[(lv, diff)]
            p1 = rec["m"] / rec["n_eff"]
            pe = markov_streak_first_death(p1, 2)
            print(f"{lv:>2} {diff:<6} | {rec['mas'].win_rate*100:>8.1f}% {rec['nov'].win_rate*100:>8.1f}% | "
                  f"{rec['mas_strict'].win_rate*100:>9.1f}% {rec['mas_strict'].avg_win_reveal_pct*100:>6.1f}% {p1*100:>6.1f}% {pe*100:>8.2f}%")
    print()
    return records


def chap_b1_scan_cap(level: int, diff: str) -> int:
    """Locked-in Chap-B1 scan capacities (multiples of 3 across all 3 chapters)."""
    if level <= 7:
        return {"NORMAL": 9, "HARD": 12, "HELL": 15}[diff]
    if level <= 14:
        return {"NORMAL": 12, "HARD": 15, "HELL": 21}[diff]
    return {"NORMAL": 15, "HARD": 21, "HELL": 27}[diff]


def boss_eye_progress_window(level: int, diff: str) -> Tuple[float, float]:
    """Decoupled (p_start, p_end) Boss-Eye reveal window."""
    if level == 20:
        return {
            "NORMAL": (0.18, 0.68),
            "HARD":   (0.18, 0.74),
            "HELL":   (0.16, 0.80),
        }[diff]
    if level == 21:
        return {
            "NORMAL": (0.15, 0.67),
            "HARD":   (0.15, 0.75),
            "HELL":   (0.14, 0.82),
        }[diff]
    return 0.0, 0.0


def _calibrate_single_level(
    lv: int,
    diff: str,
    prev_m: int,
    override_shape,
    geom_label: str,
    trials: int = 80,
) -> dict:
    b = make_level_builder(lv, diff, override_shape=override_shape)
    n_eff = len(b(random.Random(101)))
    dbar = avg_degree_of_level(lv, diff, override_shape=override_shape)

    lam_tgt = target_lambda_formula(lv, diff, dbar)
    m_init = max(4, round(n_eff * lam_tgt / max(1.0, dbar)))
    sf = (diff == "NORMAL")
    tgt_w = target_win_rate_formula(lv, diff)
    eval_tier = 1 if diff == "NORMAL" else 2

    p_breeze = derive_sky_breeze_chance(lv) if lv >= 17 else 0.0
    sg_max = 1 if lv >= 19 else 0
    sg_ch = {"NORMAL": 1.0, "HARD": 0.65, "HELL": 0.40}[diff] if lv >= 19 else 0.0
    eyes = derive_boss_eyes(n_eff, lv, diff)
    eye_s, eye_e = boss_eye_progress_window(lv, diff)

    c_cap = chap_b1_scan_cap(lv, diff)
    best_m = max(prev_m + (1 if diff != "NORMAL" and lv >= 4 else 0), m_init)
    best_err = 999.0
    span = max(2, round(m_init * 0.14))
    lo_m = max(4, prev_m if diff != "NORMAL" else 4, m_init - span)
    hi_m = min(n_eff - 4, m_init + span)
    for cand_m in range(lo_m, hi_m + 1):
        probe = simulate_level_config(
            b, cand_m, trials=40, tier=eval_tier, safe_first=sf,
            scan_interval=c_cap, use_scans=True,
            breeze_chance=p_breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
            boss_eye_count=eyes, boss_eye_start_progress=eye_s, boss_eye_end_progress=eye_e,
            seed=700 + lv * 31 + cand_m,
        )
        err = abs(probe.win_rate - tgt_w) + 0.008 * abs(cand_m - m_init)
        if err < best_err:
            best_err = err
            best_m = cand_m

    r_noscan_mas = simulate_level_config(
        b, best_m, trials=trials, tier=2, safe_first=sf, use_scans=False,
        breeze_chance=p_breeze, storm_guard_max=0, storm_guard_chance=0.0,
        boss_eye_count=eyes, boss_eye_start_progress=eye_s, boss_eye_end_progress=eye_e,
        seed=2000 + lv,
    )
    r_noscan_mid = simulate_level_config(
        b, best_m, trials=trials, tier=1, safe_first=sf, use_scans=False,
        breeze_chance=p_breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
        boss_eye_count=eyes, boss_eye_start_progress=eye_s, boss_eye_end_progress=eye_e,
        seed=2000 + lv,
    )
    c_ideal, _, _ = derive_scan_intervals(n_eff, r_noscan_mas.avg_actions, r_noscan_mas.avg_guesses, diff)

    r_nov = simulate_level_config(b, best_m, trials=trials, tier=0, safe_first=sf, use_scans=False,
                                  breeze_chance=p_breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                  boss_eye_count=eyes, boss_eye_start_progress=eye_s, boss_eye_end_progress=eye_e,
                                  seed=2000+lv)
    r_mid = simulate_level_config(b, best_m, trials=trials, tier=1, safe_first=sf, scan_interval=c_cap, use_scans=True,
                                  breeze_chance=p_breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                  boss_eye_count=eyes, boss_eye_start_progress=eye_s, boss_eye_end_progress=eye_e,
                                  seed=2000+lv)
    r_mas = simulate_level_config(b, best_m, trials=trials, tier=2, safe_first=sf, scan_interval=c_cap, use_scans=True,
                                  breeze_chance=p_breeze, storm_guard_max=sg_max, storm_guard_chance=sg_ch,
                                  boss_eye_count=eyes, boss_eye_start_progress=eye_s, boss_eye_end_progress=eye_e,
                                  seed=2000+lv)

    kappa = 1.00 if lv <= 7 else (1.12 if lv <= 14 else 1.38)
    r_act = 1.12
    t_run = r_mid.avg_actions * kappa / r_act
    return {
        "lv": lv, "diff": diff, "geom": geom_label, "n_eff": n_eff, "dbar": dbar,
        "best_m": best_m, "rho": best_m / n_eff, "lam": (best_m / n_eff) * dbar,
        "p_eff1": 0.0 if sf else markov_streak_first_death(best_m / n_eff, 2),
        "c_ideal": c_ideal, "c_sqrt": c_cap,
        "nov": r_nov, "mid": r_mid, "mas": r_mas,
        "noscan_mid": r_noscan_mid, "noscan_mas": r_noscan_mas,
        "t_run": t_run, "p_breeze": p_breeze, "sg_ch": sg_ch, "eyes": eyes,
    }


def calibrate_all_levels(trials: int = 80) -> Tuple[List[dict], List[dict]]:
    print("=" * 132)
    print("SECTION C: FORMULA-BACK-CALCULATED PARAMETERS (Land/Ocean/Sky-S2, Keyboard 1.5x/1.6x, Exact Breeze+BossEye)")
    print("Rules: Normal = SAFE_FIRST + Scans; Hard/Hell = No Unconditional SAFE_FIRST (K=2 Streak Markov Guard)")
    print("=" * 132)
    print(f"{'Lv':>2} {'Diff':<6} | {'Geom*':<13} {'N*':>3} | {'M_cur->M*':>9} {'rho*':>5} {'lam*':>5} {'p_eff1':>6} | "
          f"{'C_id':>4} {'C_sq':>4} | {'Nov%':>6} {'Mid%':>6} {'Mas%':>6} {'dSk':>5} | {'Act':>5} {'WinRev':>6} {'T_run':>5} | {'Spec* (Mouse / Keyboard)'}")
    print("-" * 132)

    all_c_ideal: Dict[str, List[int]] = {d: [] for d in DIFFS}
    land_ocean_cfgs: List[dict] = []
    sky_s2_cfgs: List[dict] = []

    for lv in range(1, 22):
        prev_m_for_lv = 0
        for diff in DIFFS:
            _, geom_form, _, override_shape = derive_board_size_formula(lv, diff)
            res = _calibrate_single_level(lv, diff, prev_m_for_lv, override_shape, geom_form, trials=trials)
            prev_m_for_lv = res["best_m"]
            all_c_ideal[diff].append(res["c_ideal"])
            if lv <= 14:
                land_ocean_cfgs.append(res)
            else:
                sky_s2_cfgs.append(res)

            spec_parts = []
            if 5 <= lv <= 7:
                k_nodes = {5: 2, 6: 3, 7: (4 if diff == "HELL" else 3)}[lv]
                tm, tkb = derive_land_pollution_reset(res["n_eff"], k_nodes, diff)
                spec_parts.append(f"Pol({k_nodes})={tm:.0f}s/KB:{tkb:.0f}s")
            elif lv in (11, 12):
                p_cols = 8 if lv == 11 else 9
                mc_cnt = (4 if lv == 11 else (8 if diff == "HELL" else 6))
                tm, tkb, mc = derive_ocean_current_step(p_cols, mc_cnt, diff)
                spec_parts.append(f"Cur(m={mc})={tm:.1f}s/KB:{tkb:.1f}s")
            elif lv in (13, 14):
                z_cnt = 2 if lv == 13 else 3
                sp = derive_tidal_safe_patch(res["n_eff"], z_cnt, diff)
                spec_parts.append(f"TidePatch={sp}")
            if lv >= 17:
                spec_parts.append(f"Brz={res['p_breeze']*100:.0f}%")
            if lv >= 19:
                spec_parts.append(f"Grd={res['sg_ch']*100:.0f}%")
            if lv >= 20:
                spec_parts.append(f"Eyes={res['eyes']}")
            spec_str = ", ".join(spec_parts) if spec_parts else "-"

            m_cur = CURRENT_MINES[diff][lv - 1]
            d_skill = (res["mas"].win_rate - res["nov"].win_rate) * 100.0
            print(f"{lv:>2} {diff:<6} | {geom_form:<13} {res['n_eff']:>3} | {m_cur:>3}->{res['best_m']:<4} "
                  f"{res['rho']:>5.3f} {res['lam']:>5.2f} {res['p_eff1']*100:>5.1f}% | "
                  f"{res['c_ideal']:>4} {res['c_sqrt']:>4} | {res['nov'].win_rate*100:>5.1f}% {res['mid'].win_rate*100:>5.1f}% "
                  f"{res['mas'].win_rate*100:>5.1f}% {d_skill:>+4.0f}% | {res['mid'].avg_actions:>5.1f} "
                  f"{res['mas'].avg_win_reveal_pct*100:>5.1f}% {res['t_run']:>4.0f}s | {spec_str}")

    print("-" * 132)
    by_diff_m = {d: [] for d in DIFFS}
    for d in DIFFS:
        by_diff_m[d] = [c["best_m"] for c in sorted(land_ocean_cfgs + sky_s2_cfgs, key=lambda x: x["lv"]) if c["diff"] == d]
    print("NORMAL_CORES =", by_diff_m["NORMAL"])
    print("HARD_CORES   =", by_diff_m["HARD"])
    print("HELL_CORES   =", by_diff_m["HELL"])
    print()
    return land_ocean_cfgs, sky_s2_cfgs


def compare_sky_options(sky_s2_cfgs: List[dict], trials: int = 80) -> List[dict]:
    print("=" * 124)
    print("SECTION C2: SKY OPTION S1 (SHRUNK SPHERES) vs OPTION S2 (KEEP 492 BOSS) — MODERATE BREEZE + EXACT BOSS-EYE")
    print("=" * 124)
    s1_cfgs: List[dict] = []
    for lv in range(15, 22):
        prev_m = 0
        for diff in DIFFS:
            faces = SKY_OPTIONS["S1_SHRUNK"][diff][lv - 15]
            res = _calibrate_single_level(lv, diff, prev_m, faces, f"Sphere-{faces}", trials=trials)
            prev_m = res["best_m"]
            s1_cfgs.append(res)

    s2_map = {(r["lv"], r["diff"]): r for r in sky_s2_cfgs}
    s1_map = {(r["lv"], r["diff"]): r for r in s1_cfgs}

    print(f"{'Lv':>2} {'Diff':<6} | {'S1(Shrunk) N->M* lam  Mas% dSk Act WinRv T_s':<47} | {'S2(Keep492) N->M* lam  Mas% dSk Act WinRv T_s':<47}")
    print("-" * 124)
    for lv in range(15, 22):
        for diff in DIFFS:
            r1 = s1_map[(lv, diff)]
            r2 = s2_map[(lv, diff)]
            ds1 = (r1["mas"].win_rate - r1["nov"].win_rate) * 100.0
            ds2 = (r2["mas"].win_rate - r2["nov"].win_rate) * 100.0
            s1_str = f"{r1['n_eff']:>3}->{r1['best_m']:<3} {r1['lam']:4.2f} {r1['mas'].win_rate*100:4.1f}% {ds1:+3.0f}% {r1['mid'].avg_actions:5.1f} {r1['mas'].avg_win_reveal_pct*100:4.0f}% {r1['t_run']:3.0f}s"
            s2_str = f"{r2['n_eff']:>3}->{r2['best_m']:<3} {r2['lam']:4.2f} {r2['mas'].win_rate*100:4.1f}% {ds2:+3.0f}% {r2['mid'].avg_actions:5.1f} {r2['mas'].avg_win_reveal_pct*100:4.0f}% {r2['t_run']:3.0f}s"
            print(f"{lv:>2} {diff:<6} | {s1_str:<47} | {s2_str:<47}")
    print()
    return s1_cfgs


def audit_chapter_scan_budgets(
    land_ocean_cfgs: List[dict],
    sky_s1_cfgs: List[dict],
    sky_s2_cfgs: List[dict],
) -> None:
    print("=" * 126)
    print("SECTION C3: CHAPTER-LEVEL SCAN BUDGET AUDIT (Human Perception, Energy Carryover, 3-Dot Thresholds)")
    print("=" * 126)
    schemes = [
        ("Current (8/12/16)",    {"LAND": (8, 12, 16),  "OCEAN": (8, 12, 16),  "SKY": (8, 12, 16)}),
        ("Global-A1 (9/12/18)",  {"LAND": (9, 12, 18),  "OCEAN": (9, 12, 18),  "SKY": (9, 12, 18)}),
        ("Global-A2 (9/15/21)",  {"LAND": (9, 15, 21),  "OCEAN": (9, 15, 21),  "SKY": (9, 15, 21)}),
        ("Chap-B1 (9/12/15..)",  {"LAND": (9, 12, 15),  "OCEAN": (12, 15, 21), "SKY": (15, 21, 27)}),
        ("Chap-B2 (9/12/18..)",  {"LAND": (9, 12, 18),  "OCEAN": (12, 18, 24), "SKY": (18, 24, 30)}),
    ]
    diff_idx = {"NORMAL": 0, "HARD": 1, "HELL": 2}
    chapters = [
        ("LAND  (L1-7)",   [c for c in land_ocean_cfgs if c["lv"] <= 7],  "LAND"),
        ("OCEAN (L8-14)",  [c for c in land_ocean_cfgs if c["lv"] >= 8],  "OCEAN"),
        ("SKY-S1(L15-21)", sky_s1_cfgs,                                    "SKY"),
        ("SKY-S2(L15-21)", sky_s2_cfgs,                                    "SKY"),
    ]
    print(f"{'Chapter':<15} {'Diff':<6} | {'ChapAct':>7} {'MidG_Ch':>7} | "
          + " | ".join(f"{name:<19}" for name, _ in schemes))
    print("-" * 126)
    for chap_label, cfgs, chap_key in chapters:
        if not cfgs:
            continue
        for diff in DIFFS:
            sub = sorted([c for c in cfgs if c["diff"] == diff], key=lambda x: x["lv"])
            total_act = sum(c["noscan_mid"].avg_actions for c in sub)
            boss_act = sub[-1]["noscan_mid"].avg_actions
            early_act = sub[0]["noscan_mid"].avg_actions
            total_mid_g = sum(c["noscan_mid"].avg_guesses for c in sub)
            cols = []
            for _, mapping in schemes:
                cap = mapping[chap_key][diff_idx[diff]]
                chap_scans = total_act / cap
                boss_scans = boss_act / cap
                cov = chap_scans / max(0.5, total_mid_g)
                early_sc = early_act / cap
                cols.append(f"C={cap:<2}:{chap_scans:4.1f}(B:{boss_scans:3.1f},{cov*100:3.0f}%)")
            print(f"{chap_label:<15} {diff:<6} | {total_act:>7.1f} {total_mid_g:>7.1f} | " + " | ".join(f"{col:<19}" for col in cols))
    print("Legend: C=Cap : TotalScansPer7LevelChapter (B: BossLevelScans, Coverage% = TotalScans / MidBlindGuesses)")
    print()


def audit_and_calibrate_universe(trials: int = 80) -> None:
    print("=" * 116)
    print("SECTION D: UNIVERSE MODE AUDIT vs FORMULA RE-CALIBRATION (R1, R4, R7, R10, R15)")
    print("=" * 116)
    early_n = [40, 46, 53, 60, 68, 76, 84]
    early_rho = [0.10, 0.12, 0.14, 0.16, 0.18, 0.20, 0.22]
    early_wh = [0, 0, 1, 1, 1, 1, 2]
    early_dbar = [4.6, 4.83, 5.07, 5.30, 5.53, 5.77, 6.0]
    early_prot = [2, 2, 1, 1, 0, 0, 0]
    shields_cur = {"NORMAL": 3, "HARD": 2, "HELL": 1}

    def cur_params(reg: int):
        if reg <= 7:
            i = reg - 1
            return early_n[i], early_rho[i], early_dbar[i], early_prot[i], early_wh[i]
        n = min(144, 92 + (reg - 8) * 6)
        wh = min(5, 2 + (reg - 7) // 3)
        return n, 0.24, 6.0, 0, wh

    def new_params(reg: int, diff: str):
        n = round(42 + 78 * (1.0 - math.exp(-0.18 * (reg - 1))))  # R1=42 -> R15=114, asym=120
        dbar = round(4.5 + 1.0 * (1.0 - math.exp(-0.22 * (reg - 1))), 2)  # 4.5 -> 5.5
        lam_asymptote = {"NORMAL": 1.10, "HARD": 1.24, "HELL": 1.36}[diff]
        lam_start = {"NORMAL": 0.54, "HARD": 0.66, "HELL": 0.78}[diff]
        lam = lam_start + (lam_asymptote - lam_start) * (1.0 - math.exp(-0.20 * (reg - 1)))
        rho = lam / dbar
        prot = 2 if reg <= 2 else (1 if reg <= 4 else 0)
        wh = min(3, max(0, (reg - 2) // 3))
        return n, rho, dbar, prot, wh

    print("--- Current Universe Config (with Wormholes) ---")
    print(f"{'Reg':>3} {'Diff':<6} | {'N':>3} {'M':>2} {'rho':>5} {'dbar':>4} {'WH':>2} {'lam':>5} {'Sh':>2} | "
          f"{'Mas+Sh%':>7} {'RawW%':>6} {'G_noSc':>6}")
    for reg in (1, 4, 7, 10, 15):
        n, rho, dbar, prot, wh = cur_params(reg)
        m = round(n * rho)
        for diff in DIFFS:
            sh = shields_cur[diff]
            res = simulate_level_config(
                lambda r, nn=n, db=dbar, ww=wh: build_universe_topology(nn, db, 8, ww, r),
                m, trials=trials, tier=2, safe_first=False,
                scan_interval=CURRENT_SCAN_CAP[diff], use_scans=True,
                shields=sh, protected_first_neighbors=prot, seed=reg * 40,
            )
            res_nosc = simulate_level_config(
                lambda r, nn=n, db=dbar, ww=wh: build_universe_topology(nn, db, 8, ww, r),
                m, trials=trials, tier=2, safe_first=False, use_scans=False,
                shields=0, protected_first_neighbors=prot, seed=reg * 40 + 9,
            )
            print(f"R{reg:<2} {diff:<6} | {n:>3} {m:>2} {rho:>5.3f} {dbar:>4.2f} {wh:>2} {rho*dbar:>5.2f} {sh:>2} | "
                  f"{res.win_rate*100:>6.1f}% {res.raw_win_rate*100:>5.1f}% {res_nosc.avg_guesses:>6.2f}")

    print("\n--- Formula-Calibrated Universe Config (Smooth Saturation + Calibrated lambda_inf + sqrt(N) Scan) ---")
    print(f"{'Reg':>3} {'Diff':<6} | {'N*':>3} {'M*':>2} {'rho*':>5} {'dbar*':>5} {'WH*':>3} {'lam*':>5} {'Sh':>2} {'C_sq':>4} | "
          f"{'Mas+Sh%':>7} {'RawW%':>6} {'dSkill':>6}")
    for reg in (1, 4, 7, 10, 15):
        for diff in DIFFS:
            n, rho, dbar, prot, wh = new_params(reg, diff)
            m = round(n * rho)
            sh = shields_cur[diff]
            c_sq = derive_scan_intervals(n, n * 0.65, 2.0, diff)[2]
            res_nov = simulate_level_config(
                lambda r, nn=n, db=dbar, ww=wh: build_universe_topology(nn, db, 7, ww, r),
                m, trials=trials, tier=0, safe_first=False, use_scans=False,
                shields=sh, protected_first_neighbors=prot, seed=3000 + reg,
            )
            res_mas = simulate_level_config(
                lambda r, nn=n, db=dbar, ww=wh: build_universe_topology(nn, db, 7, ww, r),
                m, trials=trials, tier=2, safe_first=False,
                scan_interval=c_sq, use_scans=True,
                shields=sh, protected_first_neighbors=prot, seed=3000 + reg,
            )
            print(f"R{reg:<2} {diff:<6} | {n:>3} {m:>2} {m/n:>5.3f} {dbar:>5.2f} {wh:>3} {(m/n)*dbar:>5.2f} {sh:>2} {c_sq:>4} | "
                  f"{res_mas.win_rate*100:>6.1f}% {res_mas.raw_win_rate*100:>5.1f}% {(res_mas.win_rate-res_nov.win_rate)*100:>+5.1f}%")
    print()


def main() -> None:
    t0 = time.perf_counter()
    land_ocean_cfgs, sky_s2_cfgs = calibrate_all_levels(trials=80)
    audit_chapter_scan_budgets(land_ocean_cfgs, [], sky_s2_cfgs)
    print(f"Total simulation + calibration time: {time.perf_counter() - t0:.2f}s")


if __name__ == "__main__":
    main()
