# AI-DL Virtual Lab (Flutter) — Project Status

**App directory:** `aidl_vlab/`  
**Reference website:** `AI-DL-Virtual-Lab` (`complete-project` branch)

---

## 1. Build & Test Health
- `flutter analyze` → **0 issues**
- `flutter test` → **76/76 passing** (`aidl_vlab/test/`)
- `flutter build apk` → **Passing** (`app-release.apk`, 92.1 MB)
- **Future E2E specs:** Relocated to `planned_e2e_tests/` (contains Tier 1–4 tests for the 22 website simulations and 5+10 MCQs once implemented).

---

## 2. What Is Currently Implemented
- **6-Stage, 47-Experiment Curriculum & DAG:**
  - All 47 experiments (`MA-1..6`, `ST-1..9`, `SC-1..6`, `ML-1..11`, `DL-1..7`, `AI-1..8`) with codes, levels, `aim`, `outcomes`, `glossary` (4 terms each), `prerequisites`, `unlocks`, and target `simStatus`.
  - Each experiment is an **independent, self-contained file** under `aidl_vlab/lib/experiments/<stage>/`.
- **UI & Navigation:**
  - 4-tab `AppShell`: **Home** (continue card, 6 Learning Stages carousel), **Labs** (grouped by the 6 stages by default, search + filters), **Progress** (stage progress, badges, scores), **Profile** (bookmarks, reset).
  - `PathScreen` (per-stage roadmap) and 7-step `ExperimentScreen` (`Aim`, `Theory`, `Pre-test`, `Procedure`, `Simulation`, `Post-test`, `References`).
  - Mobile responsiveness & overflow hardening verified at `320x568`, `360x780`, `412x915` and up to `2.0x` text scaling.
- **TFLite & Assets (Android Ready):**
  - `tflite_flutter` (`^0.12.1`) and `image` (`^4.3.0`) configured in `aidl_vlab/pubspec.yaml`.
  - `android/app/build.gradle.kts` configured with `noCompress += listOf("tflite", "lite")`.
  - `TfliteService` / `TfliteServiceScope` wired in `aidl_vlab/lib/services/tflite_service.dart` and `main.dart`.
  - All **15 `.tflite` models** (`dl5`, `dl6`, `dl7`, `dl9`) and **73 data/image assets** (`dl5`, `dl6`, `dl8`, `dl9`) bundled under `aidl_vlab/assets/` and verified via `rootBundle`.
- **Shared Simulation Primitives:**
  - `aidl_vlab/lib/sims/sim_kit.dart`, `sim_plotters.dart`, `field.dart`.

---

## 3. What Is Currently Placeholder / Pending
- **Simulations:** **0 / 47** interactive simulations are wired in the Flutter app right now (`simulationBuilder: null` on all 47 files; UI displays `"Coming Soon"` placeholders).
- **Theory, Procedures, References & MCQs:** Empty placeholders across all 47 units (`Aim`, `outcomes`, `glossary`, `prerequisites`, and `unlocks` are populated).
- **Backend / Auth / Exports:** Student profile (`Priya`), assignments, weekly activity chart, PDF export, share, and feedback submission are local/demo-only.
- **Legacy cleanup:** The 9 old non-website Flutter simulations (`linear-regression`, `logistic-regression`, `knn`, `svm`, `random-forest`, `kmeans`, `ocr`, `posenet`, `yolo`) have been removed (still in git history if needed).

---

## 4. Experiment Breakdown (47 Total)

| Stage | Folder | Total | Ready to Port from Website (`complete-project`) | Catalogue-Only (`Coming Soon`) |
| :--- | :--- | :---: | :--- | :--- |
| **1. Mathematics** | `lib/experiments/ma/` | 6 | **5:** `MA-1`..`MA-5` *(web `ma1`–`ma5`)* | **1:** `MA-6` |
| **2. Statistics** | `lib/experiments/st/` | 9 | **8:** `ST-1`..`ST-8` *(web `st1`–`st8`)* | **1:** `ST-9` |
| **3. Soft Computing** | `lib/experiments/sc/` | 6 | **2:** `SC-2` *(web `dl1`)*, `SC-4` *(web `dl2`)* | **4:** `SC-1`, `SC-3`, `SC-5`, `SC-6` |
| **4. Machine Learning** | `lib/experiments/ml/` | 11 | **0** | **11:** `ML-1`..`ML-11` |
| **5. Deep Learning** | `lib/experiments/dl/` | 7 | **7:** `DL-1` (`dl3`), `DL-2` (`dl4`), `DL-3` (`dl5` TFLite), `DL-4` (`dl6` TFLite), `DL-5` (`dl7` TFLite), `DL-6` (`dl8` precomputed), `DL-7` (`dl9` TFLite) | **0** |
| **6. Artificial Intelligence** | `lib/experiments/ai/` | 8 | **0** | **8:** `AI-1`..`AI-8` |
| **Total** | | **47** | **22** *(currently `"Coming Soon"` in app until ported)* | **25** |

---

## 5. Teammate Workflow (Zero Merge Conflicts)
Each experiment is a single file under `aidl_vlab/lib/experiments/<stage>/`. To implement a lab:
1. Open its file (e.g., `aidl_vlab/lib/experiments/ma/ma_1_linear_algebra_visualizer.dart`).
2. Fill in `theory`, `preTest` (5 MCQs), `procedure`, `postTest` (10 MCQs), and `references`.
3. Add a simulation widget in that file (or a sibling file in the same stage folder) and wire `simulationBuilder: _buildSimulation`.
4. For TFLite labs (`DL-3`, `DL-4`, `DL-5`, `DL-7`), call `TfliteServiceScope.of(context).run(...)` with the bundled `assets/models/...` paths.
5. Do **not** edit shared catalog/registry files (`experiments.dart`, `sim_registry.dart`) — once `simulationBuilder` is non-null, the UI automatically replaces `"Coming Soon"` with the live/precomputed badge and simulation.

---

## 6. Missing Website Files Rule (For Agents)
> **If the reference website files are missing or pending** (i.e., `components/simulations/` or `lib/experiments.ts` is not found), **do not proceed or improvise** — reply with nothing but a message asking the user to place the `AI-DL-Virtual-Lab` website code (checked out on the `complete-project` branch) in the expected full directory path for the current environment (by default, the sibling directory `<workspace-parent>/AI-DL-Virtual-Lab` next to this repository, resolved as an absolute path).

