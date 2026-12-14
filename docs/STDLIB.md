# Nova Standard Library Reference — N12–N29

Cognitive, runtime, and tooling modules added in v3.0. All modules are
available via `import "std/<name>"`.

The cognitive modules N12 (associative), N13 (hdc), N14 (sdr), N15
(active_inference), N19 (resonance), N20 (atom_lifecycle), N25
(causal_library), N26 (predictive_coding), N27 (skill) and N28
(self_model) lived in `src/cognitive/` and were archived with the other
MSC libraries in audit F-11; `import "std/<name>"` for them now fails.
See [ARCHIVE.md](../ARCHIVE.md) to restore them. Values use scale-1000 fixed-point
(500 = 0.5, 1000 = 1.0) unless noted otherwise.

---

## N16 — Time Series (`import "std/timeseries"`)

Windowed aggregation, decay functions, temporal joins, and resampling.
Timestamps and values are integers.

| Function | Description |
|---|---|
| `ts_new(capacity)` | Create time series with max point count |
| `ts_append(ts, timestamp, value)` | Add a data point (maintains sorted order) |
| `ts_count(ts)` | Number of stored points |
| `ts_get(ts, index)` | Get [timestamp, value] pair at index |
| `ts_window(ts, start, end)` | Get points in time range |
| `ts_sum(ts, start, end)` | Sum of values in range |
| `ts_mean(ts, start, end)` | Mean of values in range |
| `ts_max(ts, start, end)` | Maximum value in range |
| `ts_min(ts, start, end)` | Minimum value in range |
| `ts_count_window(ts, start, end)` | Count of points in range |
| `ts_variance(ts, start, end)` | Variance of values in range (scale-1000) |
| `ts_decay_exponential(ts, half_life, now)` | Apply exponential decay |
| `ts_decay_power_law(ts, exponent, now)` | Apply power-law decay |
| `ts_join(a, b, tolerance)` | Temporal join within tolerance |
| `ts_resample(ts, interval)` | Resample with linear interpolation |
| `ts_describe(ts)` | Print summary |

---

## N17 — Audio Processing (`import "std/audio"`)

STFT, MFCC, voice activity detection. Sample values are integers.
Includes Taylor series trig and Newton's method sqrt.

| Function | Description |
|---|---|
| `audio_new(sample_rate)` | Create empty audio buffer |
| `audio_from_samples(samples, rate)` | Create from sample list |
| `audio_sample_count(a)` | Number of samples |
| `audio_get_sample(a, i)` | Get sample at index |
| `audio_set_sample(a, i, val)` | Set sample at index |
| `audio_append_samples(a, samples)` | Append sample list |
| `audio_stft(a, frame_size, hop)` | Short-time Fourier transform |
| `audio_magnitude_spectrum(frame)` | Magnitude spectrum of STFT frame |
| `audio_mfcc(a, num_coeffs, frame_size)` | Mel-frequency cepstral coefficients |
| `audio_voice_activity(a, frame_size, threshold)` | Voice activity detection |
| `audio_normalize(a)` | Normalize to [-1000, 1000] |
| `audio_energy(a)` | Total energy of signal |

---

## N18 — Node Pool (`import "std/node_pool"`)

Pre-allocated pool with O(1) claim/release via free list.
Each slot holds `node_size` fields.

| Function | Description |
|---|---|
| `pool_new(capacity, node_size)` | Create pool |
| `pool_claim(pool)` | Claim a free slot (returns index) |
| `pool_release(pool, slot)` | Release slot back to pool |
| `pool_get(pool, slot, field)` | Get field value from slot |
| `pool_set(pool, slot, field, val)` | Set field value in slot |
| `pool_get_values(pool, slot)` | Get all field values for slot |
| `pool_capacity(pool)` | Total capacity |
| `pool_used(pool)` | Used slot count |
| `pool_available(pool)` | Free slot count |
| `pool_is_used(pool, slot)` | Check if slot is in use |
| `pool_clear(pool)` | Release all slots |
| `pool_describe(pool)` | Print summary |

---

## N21 — Visualizer (`import "std/visualizer"`)

Signal-flow logging with HTML/SVG export. Tracks nodes, synapses,
and signal events.

| Function | Description |
|---|---|
| `viz_new()` | Create visualizer |
| `viz_register_node(v, id, label, x, y)` | Add node with position |
| `viz_register_synapse(v, from, to)` | Add directed edge |
| `viz_log_signal(v, from, to, mag, time)` | Log signal event |
| `viz_log_activation(v, node, mag, time)` | Log activation event |
| `viz_event_count(v)` | Total logged events |
| `viz_node_count(v)` | Number of nodes |
| `viz_synapse_count(v)` | Number of synapses |
| `viz_events_for_node(v, node_id)` | Get events involving a node |
| `viz_hottest_nodes(v, count)` | Most active nodes |
| `viz_flow_between(v, from, to)` | Total flow between two nodes |
| `viz_export_html(v, title)` | Export as HTML with embedded SVG |
| `viz_stop(v)` | Stop recording |
| `viz_clear_events(v)` | Clear event log |
| `viz_describe(v)` | Print summary |

---

## N22 — Time Machine (`import "std/time_machine"`)

Snapshot-based debugger with rewind, replay, and trajectory comparison.

| Function | Description |
|---|---|
| `tm_new(capacity)` | Create time machine with snapshot capacity |
| `tm_record_tick(tm, tick_id, snapshot)` | Save snapshot at tick |
| `tm_tick_count(tm)` | Number of recorded ticks |
| `tm_rewind_to(tm, tick_id)` | Get snapshot at tick |
| `tm_get_tick_range(tm, start, end)` | Get snapshots in range |
| `tm_replay_from(tm, tick_id)` | Get all snapshots from tick onward |
| `tm_save_trajectory(tm, name)` | Save current tick sequence as named trajectory |
| `tm_get_trajectory(tm, name)` | Retrieve saved trajectory |
| `tm_compare_trajectories(tm, n1, n2)` | Compare two trajectories |
| `tm_snapshot_at(tm, tick_id)` | Get specific snapshot |
| `tm_pause(tm)` / `tm_resume(tm)` | Pause/resume recording |
| `tm_clear(tm)` | Clear all snapshots |
| `tm_describe(tm)` | Print summary |

---

## N23 — KG Visualizer (`import "std/kg_visualizer"`)

Knowledge graph browser with BFS subgraph extraction and export to
HTML/SVG and DOT format. Requires `std/knowledge` (`src/core/knowledge.nova`),
which was archived in audit F-11 ([ARCHIVE.md](../ARCHIVE.md)), so this
module does not build until that file is restored.

| Function | Description |
|---|---|
| `kgviz_new(kg)` | Create visualizer for a knowledge graph |
| `kgviz_set_depth(v, depth)` | Set BFS traversal depth |
| `kgviz_add_filter(v, type)` | Add entity type filter |
| `kgviz_clear_filters(v)` | Remove all filters |
| `kgviz_render_subgraph(v, entity)` | BFS subgraph from entity |
| `kgviz_search(v, query)` | Search entities by substring |
| `kgviz_entity_info(v, entity)` | Get entity details |
| `kgviz_stats(v)` | Get graph statistics |
| `kgviz_export_html(v, title)` | Export subgraph as HTML/SVG |
| `kgviz_export_dot(v, title)` | Export as Graphviz DOT |
| `kgviz_describe(v)` | Print summary |

---

## N24 — Profiler (`import "std/profiler"`)

Per-section timing and event counting with flamegraph export.
Timing uses tick counts (call `prof_tick` each cycle).

| Function | Description |
|---|---|
| `prof_new()` | Create profiler |
| `prof_tick(p)` | Advance tick counter |
| `prof_set_tick(p, tick)` | Set tick counter directly |
| `prof_start_section(p, name)` | Begin timing a named section |
| `prof_end_section(p, name)` | End timing a named section |
| `prof_section_total(p, name)` | Total ticks spent in section |
| `prof_section_count(p, name)` | Number of times section was entered |
| `prof_section_average(p, name)` | Average ticks per section invocation |
| `prof_count_event(p, cat, type)` | Increment event counter |
| `prof_count_event_n(p, cat, type, n)` | Add `n` to event counter |
| `prof_get_count(p, cat, type)` | Get event count |
| `prof_report(p)` | Print timing report |
| `prof_export_flamegraph(p)` | Export as flamegraph text |
| `prof_reset(p)` | Reset all counters |
| `prof_stop(p)` / `prof_start(p)` | Pause/resume profiling |
| `prof_describe(p)` | Print summary |

---

## N29 — Federation (`import "std/federation"`)

Anonymous insight sharing between tenant instances. Local-only mode
simulates federation within one process. Its knowledge-graph hooks call
`kg_*` from `src/core/knowledge.nova`, archived in audit F-11
([ARCHIVE.md](../ARCHIVE.md)).

### Node

| Function | Description |
|---|---|
| `fed_node_new(instance_id, peers)` | Create federation node |
| `fed_extract_insight(node, cat, data, weight)` | Create insight from raw data |
| `fed_publish_insight(node, insight)` | Add insight to outbox |
| `fed_receive_insight(node, insight)` | Add insight to inbox |
| `fed_subscribe(node, category)` | Subscribe to category |
| `fed_unsubscribe(node, category)` | Unsubscribe from category |
| `fed_validate_insight(node, insight)` | Validate insight, returns trust-weighted score |
| `fed_integrate_insight(node, insight, kg)` | Integrate into knowledge graph |
| `fed_set_trust(node, peer_id, trust)` | Set trust level for peer |
| `fed_get_trust(node, peer_id)` | Get trust level (default 500) |
| `fed_inbox_count(node)` | Inbox size |
| `fed_outbox_count(node)` | Outbox size |
| `fed_get_inbox(node, i)` / `fed_get_outbox(node, i)` | Get message at index |
| `fed_clear_inbox(node)` | Clear inbox |
| `fed_close(node)` | Deactivate node |
| `fed_describe(node)` | Print summary |

### Insight structure

`[INSIGHT_TAG, id, source_id, category, content, evidence_weight, timestamp, signature]`
