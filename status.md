# AI-DL Virtual Lab (Flutter) — Project Status

**App directory:** `aidl_vlab/`  
**Reference website:** `AI-DL-Virtual-Lab` (`complete-project` branch)

---

## 1. Build & Test Health
- Previously reported targeted test results:
  - MA/ST/SC/AI labs → **138/138 passing**
  - ML-1–ML-11 → **82/82 passing**
  - DL-1–DL-7 → **42/42 passing**
  - The ML/DL suites cover math behavior, curriculum wiring, and widget layouts/interactions at `320x568` and `412x915`.
- Latest analysis reported **no warnings or errors**; Flutter 3.47 info-level `material.dart` deprecation notices remain.
- Android debug APK built, installed, and launched on the Pixel 6a emulator. Native TFLite inference on-device has not been separately verified; TFLite widget tests use fake services.
- The shared `test/catalog_and_state_test.dart` was left unchanged under the stage-isolation rule; this status does not claim that its catalog-count assertions were updated.
- **Future E2E specs:** Relocated to `planned_e2e_tests/` (contains Tier 1–4 tests for website simulations and 5+10 MCQs).

---

## 2. What Is Currently Implemented
- **40 / 47 Experiments implemented** (simulation + curriculum + tests):
  - **Mathematics (`MA-1`–`MA-5`):** `MA-1`, `MA-2`, `MA-3`, `MA-4`, `MA-5`
  - **Statistics (`ST-1`–`ST-8`):** `ST-1`, `ST-2`, `ST-3`, `ST-4`, `ST-5`, `ST-6`, `ST-7`, `ST-8`
  - **Soft Computing (`SC-1`–`SC-6`):** `SC-1`, `SC-2`, `SC-3`, `SC-4`, `SC-5`, `SC-6` *(aligned to website `sc1`–`sc6` @ `bb3cbd8`)*
  - **Artificial Intelligence (`AI-2`–`AI-4`):** `AI-2`, `AI-3`, `AI-4`
  - **Machine Learning (`ML-1`–`ML-11`):** all 11 simulations integrated and live
  - **Deep Learning (`DL-1`–`DL-7`):** all 7 integrated; DL-1–DL-5 and DL-7 live, DL-6 precomputed
- **6-Stage, 47-Experiment Curriculum & DAG:**
  - All 47 experiments (`MA-1..6`, `ST-1..9`, `SC-1..6`, `ML-1..11`, `DL-1..7`, `AI-1..8`) exist as independent files under `aidl_vlab/lib/experiments/<stage>/` with codes, levels, `aim`, `outcomes`, `glossary` (4 terms each), `prerequisites`, and `unlocks`.
- **UI & Navigation:**
  - 4-tab `AppShell`: **Home** (continue card, 6 Learning Stages carousel), **Labs** (grouped by the 6 stages by default, search + filters), **Progress** (stage progress, badges, scores), **Profile** (bookmarks, reset).
  - `PathScreen` (per-stage roadmap) and 7-step `ExperimentScreen` (`Aim`, `Theory`, `Pre-test`, `Procedure`, `Simulation`, `Post-test`, `References`).
  - Mobile responsiveness & overflow hardening verified at `320x568`, `360x780`, `412x915`.
- **TFLite & Assets (Android Ready):**
  - `tflite_flutter` (`^0.12.1`) and `image` (`^4.3.0`) configured in `aidl_vlab/pubspec.yaml`.
  - `android/app/build.gradle.kts` configured with `noCompress += listOf("tflite", "lite")`.
  - `TfliteService` / `TfliteServiceScope` wired in `aidl_vlab/lib/services/tflite_service.dart` and `main.dart`.
  - All **15 `.tflite` models** (`dl5`, `dl6`, `dl7`, `dl9`) and **73 data/image assets** (`dl5`, `dl6`, `dl8`, `dl9`) bundled under `aidl_vlab/assets/` and verified via `rootBundle`.
- **Shared Simulation Primitives:**
  - `aidl_vlab/lib/sims/sim_kit.dart`, `sim_plotters.dart`, `field.dart`.

---

## 3. What Is Currently Placeholder / Pending
- **7 / 47** experiments remain unimplemented: `MA-6`, `ST-9`, `AI-1`, and `AI-5`–`AI-8`.
- All ML and DL labs now have simulation builders and curriculum; ML-1–ML-11 are live, DL-1–DL-5 and DL-7 are live, and DL-6 is precomputed.
- **Backend / Auth / Exports:** Student profile (`Priya`), assignments, weekly activity chart, PDF export, share, and feedback submission are local/demo-only.
- **Website AI-7 Note:** On `AI-DL-Virtual-Lab` (`complete-project`), `AI-7` is *Pose Estimation with PoseNet* (currently blocked from `next build` by missing direct `@tensorflow/tfjs-core`, `@tensorflow/tfjs-backend-cpu`, `@tensorflow/tfjs-backend-webgl` dependencies in `package.json`), whereas Flutter's `AI-7` is *Propositional Logic and Bayesian Belief Networks*.

---

## 4. Stage Breakdown (47 Total)

| Stage | Folder | Total | Implemented | Remaining |
| :--- | :--- | :---: | :---: | :--- |
| **1. Mathematics** | `lib/experiments/ma/` | 6 | **5** (`MA-1`–`MA-5`) | **1** (`MA-6`) |
| **2. Statistics** | `lib/experiments/st/` | 9 | **8** (`ST-1`–`ST-8`) | **1** (`ST-9`) |
| **3. Soft Computing** | `lib/experiments/sc/` | 6 | **6** (`SC-1`–`SC-6`) | **0** |
| **4. Machine Learning** | `lib/experiments/ml/` | 11 | **11** (`ML-1`–`ML-11`) | **0** |
| **5. Deep Learning** | `lib/experiments/dl/` | 7 | **7** (`DL-1`–`DL-7`; DL-6 precomputed) | **0** |
| **6. Artificial Intelligence** | `lib/experiments/ai/` | 8 | **3** (`AI-2`, `AI-3`, `AI-4`) | **5** (`AI-1`, `AI-5`–`AI-8`) |
| **Total** | | **47** | **40** | **7** |

---

## 5. Complete Experiment Catalogue (47 Experiments)

Legend: ✅ = Implemented (live or precomputed simulation, full theory/procedure/5+10 MCQs/references, and tests) · ⏳ = Not implemented yet (`simulationBuilder: null`)

### Stage 1: Mathematics (`lib/experiments/ma/`) — 5 / 6 Implemented
- [x] ✅ **MA-1** — Linear Algebra Visualizer *(live sim + curriculum + `test/ma1_test.dart`)*
- [x] ✅ **MA-2** — Numerical Methods: Bisection and Newton-Raphson *(live sim + curriculum + `test/ma2_test.dart`)*
- [x] ✅ **MA-3** — Calculus and Gradient Descent *(live sim + curriculum + `test/ma3_test.dart`)*
- [x] ✅ **MA-4** — Eigenvalues and Eigenvectors *(live sim + curriculum + `test/ma4_test.dart`)*
- [x] ✅ **MA-5** — Convex and Non-Convex Optimization *(live sim + curriculum + `test/ma5_test.dart`)*
- [ ] ⏳ **MA-6** — Singular Value Decomposition and Matrix Calculus *(not implemented yet; not on website)*

### Stage 2: Statistics (`lib/experiments/st/`) — 8 / 9 Implemented
- [x] ✅ **ST-1** — Probability Distributions Simulator *(live sim + curriculum + `test/st1_test.dart`)*
- [x] ✅ **ST-2** — Sampling Distribution and Central Limit Theorem *(live sim + curriculum + `test/st2_test.dart`)*
- [x] ✅ **ST-3** — Hypothesis Testing and Statistical Power *(live sim + curriculum + `test/st3_test.dart`)*
- [x] ✅ **ST-4** — Bootstrap and Permutation Testing *(live sim + curriculum + `test/st4_test.dart`)*
- [x] ✅ **ST-5** — Bayesian Inference Simulator *(live sim + curriculum + `test/st5_test.dart`)*
- [x] ✅ **ST-6** — Statistical Quality Control *(live sim + curriculum + `test/st6_test.dart`)*
- [x] ✅ **ST-7** — Design of Experiments *(live sim + curriculum + `test/st7_test.dart`)*
- [x] ✅ **ST-8** — Time Series Analysis and Forecasting *(live sim + curriculum + `test/st8_test.dart`)*
- [ ] ⏳ **ST-9** — Multivariate Covariance and Maximum Likelihood Estimation *(not implemented yet; not on website)*

### Stage 3: Soft Computing (`lib/experiments/sc/`) — 6 / 6 Implemented
- [x] ✅ **SC-1** — McCulloch-Pitts Neuron and Perceptron Learning *(live sim + curriculum + `test/sc1_test.dart`)*
- [x] ✅ **SC-2** — Activation Function Explorer *(live sim + curriculum + `test/sc2_test.dart`)*
- [x] ✅ **SC-3** — Hebbian Learning and ADALINE Delta Rule *(live sim + curriculum + `test/sc3_test.dart`)*
- [x] ✅ **SC-4** — Neural Network Training and Backpropagation *(live sim + curriculum + `test/sc4_test.dart`)*
- [x] ✅ **SC-5** — Kohonen Self-Organizing Maps and Competitive Learning *(live sim + curriculum + `test/sc5_test.dart`)*
- [x] ✅ **SC-6** — Hopfield Network and Bidirectional Associative Memory *(live sim + curriculum + `test/sc6_test.dart`; aligned to website `sc6`)*

### Stage 4: Machine Learning (`lib/experiments/ml/`) — 11 / 11 Implemented
- [x] ✅ **ML-1** — Decision Tree Visualization and Overfitting *(web `ml1`)*
- [x] ✅ **ML-2** — K-Nearest Neighbors *(web `ml2`; filename/title aligned to implemented algorithm)*
- [x] ✅ **ML-3** — K-Means Clustering *(web `ml3`; filename/title aligned to implemented algorithm)*
- [x] ✅ **ML-4** — Model Evaluation and Cross-Validation *(web `ml4`)*
- [x] ✅ **ML-5** — Principal Component Analysis *(web `ml5`)*
- [x] ✅ **ML-6** — Missing Data Imputation *(web `ml6`)*
- [x] ✅ **ML-7** — Anomaly Detection *(web `ml7`)*
- [x] ✅ **ML-8** — Logistic Regression *(web `ml8`; filename/title aligned to implemented algorithm)*
- [x] ✅ **ML-9** — Support Vector Machine *(web `ml9`)*
- [x] ✅ **ML-10** — Random Forest *(web `ml10`; filename/title aligned to implemented algorithm)*
- [x] ✅ **ML-11** — Ensemble Learning *(web `ml11`; filename/title aligned to implemented algorithm)*

### Stage 5: Deep Learning (`lib/experiments/dl/`) — 7 / 7 Implemented
- [x] ✅ **DL-1** — Optimizers and Learning Rate Comparison *(web `dl3`; pure Dart math)*
- [x] ✅ **DL-2** — Overfitting and Regularization *(web `dl4`; pure Dart math)*
- [x] ✅ **DL-3** — Autoencoders *(web `dl5`; TFLite)*
- [x] ✅ **DL-4** — CNN Feature Map Visualization (MobileNetV2) *(web `dl6`; TFLite)*
- [x] ✅ **DL-5** — CNN Image Classification *(web `dl7`; TFLite)*
- [x] ✅ **DL-6** — Inception-ResNet Feature Visualization *(web `dl8`; precomputed assets)*
- [x] ✅ **DL-7** — Transformer Attention Mechanism Visualizer *(web `dl9`; TFLite)*

### Stage 6: Artificial Intelligence (`lib/experiments/ai/`) — 3 / 8 Implemented
- [ ] ⏳ **AI-1** — Search Algorithms Visualizer: BFS, DFS and A* *(not implemented yet; Coming Soon on website)*
- [x] ✅ **AI-2** — Constraint Satisfaction Problems *(live sim + curriculum + `test/ai2_test.dart`)*
- [x] ✅ **AI-3** — Fuzzy Logic Simulator *(live sim + curriculum + `test/ai3_test.dart`)*
- [x] ✅ **AI-4** — Genetic Algorithm and Traveling Salesperson Problem *(live sim + curriculum + `test/ai4_test.dart`)*
- [ ] ⏳ **AI-5** — Reinforcement Learning: Q-learning Gridworld *(not implemented yet; Coming Soon on website)*
- [ ] ⏳ **AI-6** — Adversarial Search: Minimax and Alpha-Beta Pruning *(not implemented yet; not on website)*
- [ ] ⏳ **AI-7** — Propositional Logic and Bayesian Belief Networks *(not implemented yet; website `ai7` is PoseNet)*
- [ ] ⏳ **AI-8** — Deep Reinforcement Learning and Autonomous Agents *(not implemented yet; not on website)*

---

## 6. Teammate Workflow (Zero Merge Conflicts)
Each experiment has a curriculum/stub file and may have sibling math/simulation files under `aidl_vlab/lib/experiments/<stage>/`. To implement a remaining lab:
1. Open its file (e.g., `aidl_vlab/lib/experiments/ai/ai_4_genetic_algorithm_and_traveling_salesperson_problem.dart`).
2. Fill in `theory`, `preTest` (5 MCQs), `procedure`, `postTest` (10 MCQs), and `references`.
3. Add a simulation widget in sibling `<code_>_math.dart` / `<code_>_sim.dart` files in the same stage folder and wire `simStatus: SimStatus.live` + `simulationBuilder: _buildSimulation`.
4. For TFLite labs (`DL-3`, `DL-4`, `DL-5`, `DL-7`), call `TfliteServiceScope.of(context).run(...)` with the bundled `assets/models/...` paths.
5. Add a focused `<code_>_test.dart` file in `aidl_vlab/test/` and do **not** edit shared catalog/registry/test files (`experiments.dart`, `sim_registry.dart`, `catalog_and_state_test.dart`).

---

## 7. Current Worktree Note
- The ML/DL integration and this status update are uncommitted; no commit or push has been made.
- Other existing worktree changes are outside the ML/DL experiment folders: Android Gradle settings, `pubspec.lock`, generated Linux plugin registrants, and a generated Android build report. Review these separately and do not include them in an ML/DL-only commit unless intended.
- The website checkout was not modified.

---

## 8. Missing Website Files Rule (For Agents)
> **If the reference website files are missing or pending** (i.e., `components/simulations/` or `lib/experiments.ts` is not found), **do not proceed or improvise** — reply with nothing but a message asking the user to place the `AI-DL-Virtual-Lab` website code (checked out on the `complete-project` branch) in the expected full directory path for the current environment (by default, the sibling directory `<workspace-parent>/AI-DL-Virtual-Lab` next to this repository, resolved as an absolute path).
