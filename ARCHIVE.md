# Archive

Code removed from the main line, kept here so it can be found and restored.

## MSC libraries (audit F-11)

**Removed:** the Moment-Signal Computing ("MSC") libraries `src/core/`,
`src/mind/`, `src/agent/` and `src/cognitive/` (38 files, 15,299 lines),
together with the 28 tests and 18 examples that existed only to use them
(84 files, 22,009 lines in all).

**Why:** audit finding F-11. The libraries were orphaned: nothing outside
their own tests and examples used them, and CrossEngin, NOVA's main
consumer, imports only `std/*` runtime modules. Owner decision
2026-12-14: remove them from the main line and record them here so they
can be restored.

**Last commit that contains every removed path:**
`bd793477a3e2b38386c0f35c9941b085379e6eab`
(all removed files are present, unchanged, at that commit). Restore with
`git checkout <sha> -- <path>`, for example:

```bash
# the four libraries
git checkout bd793477a3e2b38386c0f35c9941b085379e6eab -- src/core src/mind src/agent src/cognitive
# one test or example
git checkout bd793477a3e2b38386c0f35c9941b085379e6eab -- tests/test_soul.nova examples/soul_demo.nova
```

### Edits made alongside the removal

Restoring the files alone does not restore everything; these edits were
made in the same change (compare each file with the commit above,
`git diff bd793477a3e2b38386c0f35c9941b085379e6eab -- <path>`, to see or revert them):

| File | Change |
|---|---|
| `src/pkg/pkg.nova` | Dropped the std-package registrations that resolved into the removed directories: `rag`, `cognitive_llm`, `synapse`, `gates`, `parts`, `reader`, `signal`, `knowledge`, `signal_flow`, `associative`, `hdc`, `sdr`, `active_inference`, `resonance`, `atom_lifecycle`, `causal_library`, `predictive_coding`, `skill`, `self_model`. `import "std/<name>"` for them now fails with "cannot import". |
| `src/compiler/compiler.nova` | Dropped the `src/core/`, `src/agent/`, `src/cognitive/` std search paths (relative and under the NOVA root) and the `_dep_add` entries of the packages above. The compiler never imported anything from these directories; `make bin/nova` and `make self-host` pass without them. |
| `tests/run_tests.sh` | Dropped the 22 `case` blocks that concatenated library files for the removed tests; `test_federation` and `test_kg_visualizer` no longer concatenate `src/core/knowledge.nova`. |
| `tests/known_failures.txt` | Dropped the 9 removed tests that were listed (failing) there: `test_associative`, `test_cognitive_llm`, `test_concept`, `test_flow_ops`, `test_imagination`, `test_m8_mind`, `test_m9_fullsystem`, `test_mind`, `test_scheduler`. The other 19 removed tests passed before the removal. |
| `tests/test_n4_runtime.nova` | Dropped its one `src/core/safety.nova` check (`safety_sanitize_output`); the rest of the test is unchanged and passes. |
| `tests/test_m9_selfhost.sh` | Dropped Parts B and C (bundling and running the cognitive system and the agent); Part A, the self-host fixpoint, remains. |
| `Makefile` | Dropped the `agent` target and the "Core types" / "Mind systems" lines of `make stats`. |
| Docs | README.md, ARCHITECTURE.md, ANALYSIS.md, docs/STDLIB.md, docs/LANGUAGE_REFERENCE.md, docs/USE_CASES.md, docs/COMPARISON.md and docs/TOUR.md no longer present these libraries as available. NEXT_SESSION.md is a historical log and was left as is. |

### What still refers to the removed code

- **Language syntax.** The compiler still parses `mind` / `soul` /
  `system` / `path` blocks and the flow operators (`~>`, `=>>`, ...).
  Codegen lowers them to calls such as `node_new`, `soul_new`,
  `system_new`, `channel_*` and `scheduler_*`, which were defined in the
  removed files, so a program using that syntax fails with "undeclared
  callee" unless they are restored. Removing the syntax itself is a
  separate decision.
- **`src/runtime/scheduler.nova`** calls node / signal / channel functions
  from `src/core/`.
- **`src/runtime/federation.nova`** and **`src/tooling/kg_visualizer.nova`**
  call `kg_*` from `src/core/knowledge.nova` (`std/kg_visualizer` still
  declares a dependency on `std/knowledge`). Their tests,
  `test_federation` and `test_kg_visualizer`, were already listed in
  `tests/known_failures.txt` and still are.
- `examples/basic_mind.nova` and `examples/moment_signal.nova` are syntax
  sketches that did not compile before the removal either;
  `examples/full_mind.nova` and `examples/signal_processing.nova` define
  their own helpers and still compile.

### Removed files

### Library: `src/core/` (core MSC types)

19 files, 7,193 lines.

| File | Lines |
|---|---:|
| `src/core/belief.nova` | 119 |
| `src/core/channel.nova` | 226 |
| `src/core/concept.nova` | 510 |
| `src/core/gates.nova` | 356 |
| `src/core/goal.nova` | 249 |
| `src/core/imagination.nova` | 342 |
| `src/core/knowledge.nova` | 563 |
| `src/core/moment.nova` | 275 |
| `src/core/node.nova` | 831 |
| `src/core/parts.nova` | 262 |
| `src/core/path.nova` | 295 |
| `src/core/reader.nova` | 431 |
| `src/core/safety.nova` | 295 |
| `src/core/signal.nova` | 493 |
| `src/core/signal_flow.nova` | 322 |
| `src/core/similarity.nova` | 276 |
| `src/core/soul.nova` | 796 |
| `src/core/synapse.nova` | 259 |
| `src/core/system.nova` | 293 |

### Library: `src/mind/` (mind systems)

5 files, 2,800 lines.

| File | Lines |
|---|---:|
| `src/mind/academic.nova` | 562 |
| `src/mind/emotion.nova` | 412 |
| `src/mind/experiential.nova` | 495 |
| `src/mind/memory.nova` | 504 |
| `src/mind/reasoning.nova` | 827 |

### Library: `src/agent/` (agent, cognitive LLM, RAG)

4 files, 2,156 lines.

| File | Lines |
|---|---:|
| `src/agent/agent.nova` | 957 |
| `src/agent/cognitive_llm.nova` | 331 |
| `src/agent/preprocess.nova` | 279 |
| `src/agent/rag.nova` | 589 |

### Library: `src/cognitive/` (computational primitives)

10 files, 3,150 lines.

| File | Lines |
|---|---:|
| `src/cognitive/active_inference.nova` | 357 |
| `src/cognitive/associative.nova` | 238 |
| `src/cognitive/atom_lifecycle.nova` | 310 |
| `src/cognitive/causal_library.nova` | 692 |
| `src/cognitive/hdc.nova` | 146 |
| `src/cognitive/predictive_coding.nova` | 339 |
| `src/cognitive/resonance.nova` | 251 |
| `src/cognitive/sdr.nova` | 266 |
| `src/cognitive/self_model.nova` | 306 |
| `src/cognitive/skill.nova` | 245 |

### Tests that existed only to exercise these libraries

28 files, 4,719 lines.

| File | Lines |
|---|---:|
| `tests/test_active_inference.nova` | 59 |
| `tests/test_associative.nova` | 76 |
| `tests/test_atom_lifecycle.nova` | 78 |
| `tests/test_belief.nova` | 69 |
| `tests/test_causal_library.nova` | 45 |
| `tests/test_cognitive_llm.nova` | 59 |
| `tests/test_concept.nova` | 265 |
| `tests/test_flow_ops.nova` | 226 |
| `tests/test_goal.nova` | 76 |
| `tests/test_hdc.nova` | 57 |
| `tests/test_imagination.nova` | 77 |
| `tests/test_knowledge.nova` | 326 |
| `tests/test_m7_core.nova` | 350 |
| `tests/test_m8_mind.nova` | 339 |
| `tests/test_m9_fullsystem.nova` | 509 |
| `tests/test_mind.nova` | 234 |
| `tests/test_predictive_coding.nova` | 71 |
| `tests/test_resonance.nova` | 77 |
| `tests/test_safety_audit.nova` | 75 |
| `tests/test_scheduler.nova` | 332 |
| `tests/test_sdr.nova` | 70 |
| `tests/test_security.nova` | 269 |
| `tests/test_self_model.nova` | 65 |
| `tests/test_skill.nova` | 62 |
| `tests/test_soul.nova` | 172 |
| `tests/test_stream.nova` | 234 |
| `tests/test_sys_syntax.nova` | 130 |
| `tests/test_system.nova` | 317 |

### Examples that existed only to use these libraries

18 files, 1,991 lines.

| File | Lines |
|---|---:|
| `examples/active_inference_demo.nova` | 82 |
| `examples/associative_demo.nova` | 61 |
| `examples/atom_lifecycle_demo.nova` | 97 |
| `examples/causal_library_demo.nova` | 68 |
| `examples/hdc_demo.nova` | 77 |
| `examples/predictive_coding_demo.nova` | 70 |
| `examples/resonance_demo.nova` | 88 |
| `examples/sdr_demo.nova` | 88 |
| `examples/self_model_demo.nova` | 82 |
| `examples/skill_demo.nova` | 75 |
| `examples/flow_operators.nova` | 90 |
| `examples/mind_declaration.nova` | 103 |
| `examples/knowledge_demo.nova` | 235 |
| `examples/security_demo.nova` | 139 |
| `examples/soul_demo.nova` | 194 |
| `examples/stream_demo.nova` | 184 |
| `examples/system_demo.nova` | 124 |
| `examples/system_syntax_demo.nova` | 134 |

