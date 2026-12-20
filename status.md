# AI-DL Virtual Lab (Flutter) — Project Status

**App directory:** `aidl_vlab/`  
**Reference website:** `AI-DL-Virtual-Lab` (`complete-project` branch)

---

## 1. Build & Test Health
- `flutter analyze` → **0 issues**
- Per-lab suites (`test/ma1_test.dart`–`ma5_test.dart`, `test/st1_test.dart`–`st8_test.dart`, `test/sc1_test.dart`–`sc6_test.dart`, `test/ai2_test.dart`–`ai4_test.dart`) → **138/138 passing** (math parity, curriculum wiring, and `320x568` / `412x915` responsive layout tests)
- *(Note: Shared `test/catalog_and_state_test.dart` still asserts the baseline `21 live` status-flag count from before `AI-2`/`AI-3`/`AI-4` were enabled and is left untouched for stage isolation.)*
- **Future E2E specs:** Relocated to `planned_e2e_tests/` (contains Tier 1–4 tests for website simulations and 5+10 MCQs).

---

## 2. What Is Currently Implemented
- **22 / 47 Interactive Experiments (Simulation + Theory + Procedure + 5 Pre-test + 10 Post-test + References + Unit/Widget Tests):**
  - **Mathematics (`MA-1`–`MA-5`):** `MA-1`, `MA-2`, `MA-3`, `MA-4`, `MA-5`
  - **Statistics (`ST-1`–`ST-8`):** `ST-1`, `ST-2`, `ST-3`, `ST-4`, `ST-5`, `ST-6`, `ST-7`, `ST-8`
  - **Soft Computing (`SC-1`–`SC-6`):** `SC-1`, `SC-2`, `SC-3`, `SC-4`, `SC-5`, `SC-6` *(aligned to website `sc1`–`sc6` @ `bb3cbd8`)*
  - **Artificial Intelligence (`AI-2`–`AI-4`):** `AI-2`, `AI-3`, `AI-4`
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
- **Simulations & Curriculum:** **25 / 47** experiments still have `simulationBuilder: null` and empty `theory`, `procedure`, `preTest`, `postTest`, and `references` (UI displays `"Coming Soon"` placeholders).
  - Note: `DL-1..7` carry target `simStatus: live`/`precomputed` flags for pending builds, while `MA-6`, `ST-9`, `ML-1..11`, `AI-1`, and `AI-5..8` carry `simStatus: comingSoon`.
- **Backend / Auth / Exports:** Student profile (`Priya`), assignments, weekly activity chart, PDF export, share, and feedback submission are local/demo-only.
- **Website AI-7 Note:** On `AI-DL-Virtual-Lab` (`complete-project`), `AI-7` is *Pose Estimation with PoseNet* (currently blocked from `next build` by missing direct `@tensorflow/tfjs-core`, `@tensorflow/tfjs-backend-cpu`, `@tensorflow/tfjs-backend-webgl` dependencies in `package.json`), whereas Flutter's `AI-7` is *Propositional Logic and Bayesian Belief Networks*.

---

## 4. Stage Breakdown (47 Total)

| Stage | Folder | Total | Implemented in Flutter | Pending (Website Ready to Port) | Pending (Catalogue-Only / No Website Sim) |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **1. Mathematics** | `lib/experiments/ma/` | 6 | **5** (`MA-1`..`MA-5`) | **0** | **1** (`MA-6`) |
| **2. Statistics** | `lib/experiments/st/` | 9 | **8** (`ST-1`..`ST-8`) | **0** | **1** (`ST-9`) |
| **3. Soft Computing** | `lib/experiments/sc/` | 6 | **6** (`SC-1`..`SC-6`) | **0** | **0** |
| **4. Machine Learning** | `lib/experiments/ml/` | 11 | **0** | **11** (`ML-1`..`ML-11` / web `ml1`–`ml11`) | **0** |
| **5. Deep Learning** | `lib/experiments/dl/` | 7 | **0** | **7** (`DL-1`..`DL-7` / web `dl3`–`dl9`) | **0** |
| **6. Artificial Intelligence** | `lib/experiments/ai/` | 8 | **3** (`AI-2`, `AI-3`, `AI-4`) | **0** *(web also has broken `ai7` PoseNet)* | **5** (`AI-1`, `AI-5`, `AI-6`, `AI-7`, `AI-8`) |
| **Total** | | **47** | **22** | **18** | **7** |

---

## 5. Complete Experiment Catalogue (47 Experiments)

Legend: ✅ = Implemented (live simulation, full theory/procedure/5+10 MCQs/references, and tests) · ⏳ = Not implemented yet (`simulationBuilder: null`)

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

### Stage 4: Machine Learning (`lib/experiments/ml/`) — 0 / 11 Implemented
- [ ] ⏳ **ML-1** — Decision Tree Visualization and Overfitting *(not implemented yet; website `ml1`)*
- [ ] ⏳ **ML-2** — Model Evaluation and Cross-Validation *(not implemented yet; website `ml2`)*
- [ ] ⏳ **ML-3** — Principal Component Analysis *(not implemented yet; website `ml3`)*
- [ ] ⏳ **ML-4** — Missing Data Imputation *(not implemented yet; website `ml4`)*
- [ ] ⏳ **ML-5** — Anomaly Detection *(not implemented yet; website `ml5`)*
- [ ] ⏳ **ML-6** — Ensemble Learning *(not implemented yet; website `ml6`)*
- [ ] ⏳ **ML-7** — Linear and Regularized Regression *(not implemented yet; website `ml7`)*
- [ ] ⏳ **ML-8** — Logistic Regression and K-Nearest Neighbors *(not implemented yet; website `ml8`)*
- [ ] ⏳ **ML-9** — Support Vector Machines and Kernel Methods *(not implemented yet; website `ml9`)*
- [ ] ⏳ **ML-10** — Unsupervised Clustering: K-Means, DBSCAN and GMM *(not implemented yet; website `ml10`)*
- [ ] ⏳ **ML-11** — Gradient Boosting and Feature Engineering *(not implemented yet; website `ml11`)*

### Stage 5: Deep Learning (`lib/experiments/dl/`) — 0 / 7 Implemented
- [ ] ⏳ **DL-1** — Optimizers and Learning Rate Comparison *(not implemented yet; website `dl3`)*
- [ ] ⏳ **DL-2** — Overfitting and Regularization *(not implemented yet; website `dl4`)*
- [ ] ⏳ **DL-3** — Autoencoders *(not implemented yet; website `dl5` TFLite)*
- [ ] ⏳ **DL-4** — CNN Feature Map Visualization (MobileNetV2) *(not implemented yet; website `dl6` TFLite)*
- [ ] ⏳ **DL-5** — CNN Image Classification *(not implemented yet; website `dl7` TFLite)*
- [ ] ⏳ **DL-6** — Inception-ResNet Feature Visualization *(not implemented yet; website `dl8` precomputed)*
- [ ] ⏳ **DL-7** — Transformer Attention Mechanism Visualizer *(not implemented yet; website `dl9` TFLite)*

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
Each experiment is a single file under `aidl_vlab/lib/experiments/<stage>/`. To implement a lab:
1. Open its file (e.g., `aidl_vlab/lib/experiments/ai/ai_4_genetic_algorithm_and_traveling_salesperson_problem.dart`).
2. Fill in `theory`, `preTest` (5 MCQs), `procedure`, `postTest` (10 MCQs), and `references`.
3. Add a simulation widget in sibling `<code_>_math.dart` / `<code_>_sim.dart` files in the same stage folder and wire `simStatus: SimStatus.live` + `simulationBuilder: _buildSimulation`.
4. For TFLite labs (`DL-3`, `DL-4`, `DL-5`, `DL-7`), call `TfliteServiceScope.of(context).run(...)` with the bundled `assets/models/...` paths.
5. Add a focused `<code_>_test.dart` file in `aidl_vlab/test/` and do **not** edit shared catalog/registry/test files (`experiments.dart`, `sim_registry.dart`, `catalog_and_state_test.dart`).

---

## 7. Missing Website Files Rule (For Agents)
> **If the reference website files are missing or pending** (i.e., `components/simulations/` or `lib/experiments.ts` is not found), **do not proceed or improvise** — reply with nothing but a message asking the user to place the `AI-DL-Virtual-Lab` website code (checked out on the `complete-project` branch) in the expected full directory path for the current environment (by default, the sibling directory `<workspace-parent>/AI-DL-Virtual-Lab` next to this repository, resolved as an absolute path).
