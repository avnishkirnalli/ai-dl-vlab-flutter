# AI-DL Virtual Lab (Flutter) — Project Status

**App directory:** `aidl_vlab/`  
**Reference website:** `AI-DL-Virtual-Lab` (`complete-project` branch @ `16e9140`)

---

## 1. Build & Test Health
- Verified test results:
  - Phase 1 completion labs (`ma6`, `st9`, `ai1`, `ai5`, `ai6`, `ai7`, `ai8`) → **40/40 passing** (`320x568` & `412x915` responsive layout verified)
  - Earlier MA/ST/SC/AI labs (`ma1`–`ma5`, `st1`–`st8`, `sc1`–`sc6`, `ai2`–`ai4`) → **138/138 passing**
  - ML-1–ML-11 & DL labs → **124/124 passing** (at integration time)
  - Home, Auth & Profile, Info screens, and TFLite service tests → **27/27 passing**
- `flutter analyze` → **0 issues found**.
- `test/catalog_and_state_test.dart` updated for the 49-experiment catalogue (`[6, 9, 6, 11, 9, 8]`, `48 live`, `1 precomputed` = `DL-8`, `0 comingSoon`), actual `DL-1`–`DL-9` titles, and a bidirectionally consistent acyclic `prerequisites ↔ unlocks` DAG.
- Native on-device TFLite inference (`DL-5`, `DL-7`, `DL-9`, etc.) has not been separately smoke-tested on hardware; widget tests use fake TFLite services.
- **Future E2E specs:** Relocated to `planned_e2e_tests/`.

---

## 2. What Is Currently Implemented
- **49 / 49 Experiments implemented (100%):**
  - **Mathematics (`MA-1`–`MA-6`):** all 6 live
  - **Statistics (`ST-1`–`ST-9`):** all 9 live
  - **Soft Computing (`SC-1`–`SC-6`):** all 6 live *(aligned to website `sc1`–`sc6` @ `bb3cbd8`)*
  - **Machine Learning (`ML-1`–`ML-11`):** all 11 live
  - **Deep Learning (`DL-1`–`DL-9`):** 8 live (`DL-1`–`DL-7`, `DL-9`), 1 precomputed (`DL-8`)
  - **Artificial Intelligence (`AI-1`–`AI-8`):** all 8 live *(aligned to website `SearchSim`, `CSP`, `Fuzzy`, `GA`, `Qlearning`, `OcrSim`, `PoseNet`, `YoloSim`)*
- **6-Stage, 49-Experiment Curriculum & DAG:**
  - All 49 experiments exist as independent files under `aidl_vlab/lib/experiments/<stage>/` with codes, levels, `aim`, `outcomes`, `glossary` (4 terms each), `prerequisites`, and bidirectionally synced `unlocks`.
- **UI & Navigation:**
  - 4-tab `AppShell`: **Home**, **Labs**, **Progress**, **Profile**.
  - `PathScreen` (per-stage roadmap) and 7-step `ExperimentScreen` (`Aim`, `Theory`, `Pre-test`, `Procedure`, `Simulation`, `Post-test`, `References`).
  - Mobile responsiveness & overflow hardening verified at `320x568` and `412x915`.
- **TFLite & Assets (Android Ready):**
  - `tflite_flutter` (`^0.12.1`) and `image` (`^4.3.0`) configured in `aidl_vlab/pubspec.yaml`.
  - All **15 `.tflite` models** and **73 data/image assets** bundled under `aidl_vlab/assets/` and verified via `rootBundle`.
- **Supabase Auth, Profile & Info Screens (Live):**
  - `supabase_flutter` (`^2.18.5`) wired to the shared `ai-dl-virtual-lab` Supabase project (**Email & Password only**).
  - Real `Sign In` / `Create Account` (`auth_screen.dart`), live `public.profiles` display & name editing (`profile_screen.dart`), and email verification handling (`mailer_autoconfirm: false`).
  - `android.permission.INTERNET` enabled in `android/app/src/main/AndroidManifest.xml`.
  - **About**, **Our Team**, and **Contact & Feedback** screens under **Profile → Info & Help**.
- **Shared Simulation Primitives:**
  - `aidl_vlab/lib/sims/sim_kit.dart`, `sim_plotters.dart`, `field.dart`.

---

## 3. Pending / Future Enhancements
- **Website Parity Polish:** Check `DL-5` quick-draw sample presets (`"3"`, `"7"`, `"circle"`, `"triangle"`) and optional native diagrams/theory parity audit against `AI-DL-Virtual-Lab` @ `16e9140`.
- **Backend Progress Sync / Exports:** Student progress, quiz scores, and bookmarks remain local-first in `SharedPreferences` (the website's Supabase schema has no progress/attempts tables yet).

---

## 4. Stage Breakdown (49 Total)

| Stage | Folder | Total | Implemented | Remaining |
| :--- | :--- | :---: | :---: | :--- |
| **1. Mathematics** | `lib/experiments/ma/` | 6 | **6** (`MA-1`–`MA-6`) | **0** |
| **2. Statistics** | `lib/experiments/st/` | 9 | **9** (`ST-1`–`ST-9`) | **0** |
| **3. Soft Computing** | `lib/experiments/sc/` | 6 | **6** (`SC-1`–`SC-6`) | **0** |
| **4. Machine Learning** | `lib/experiments/ml/` | 11 | **11** (`ML-1`–`ML-11`) | **0** |
| **5. Deep Learning** | `lib/experiments/dl/` | 9 | **9** (`DL-1`–`DL-9`; `DL-8` precomputed) | **0** |
| **6. Artificial Intelligence** | `lib/experiments/ai/` | 8 | **8** (`AI-1`–`AI-8`) | **0** |
| **Total** | | **49** | **49** | **0** |

---

## 5. Complete Experiment Catalogue (49 Experiments)

Legend: ✅ = Implemented (live or precomputed simulation, curriculum, MCQs, references, and tests)

### Stage 1: Mathematics (`lib/experiments/ma/`) — 6 / 6 Implemented
- [x] ✅ **MA-1** — Linear Algebra Visualizer
- [x] ✅ **MA-2** — Numerical Methods: Bisection and Newton-Raphson
- [x] ✅ **MA-3** — Calculus and Gradient Descent
- [x] ✅ **MA-4** — Eigenvalues and Eigenvectors
- [x] ✅ **MA-5** — Convex and Non-Convex Optimization
- [x] ✅ **MA-6** — Backpropagation: The Chain Rule on a Computational Graph *(aligned to website `ma6`)*

### Stage 2: Statistics (`lib/experiments/st/`) — 9 / 9 Implemented
- [x] ✅ **ST-1** — Probability Distributions Simulator
- [x] ✅ **ST-2** — Sampling Distribution and Central Limit Theorem
- [x] ✅ **ST-3** — Hypothesis Testing and Statistical Power
- [x] ✅ **ST-4** — Bootstrap and Permutation Testing
- [x] ✅ **ST-5** — Bayesian Inference Simulator
- [x] ✅ **ST-6** — Statistical Quality Control
- [x] ✅ **ST-7** — Design of Experiments
- [x] ✅ **ST-8** — Time Series Analysis and Forecasting
- [x] ✅ **ST-9** — Linear and Multiple Linear Regression *(aligned to website `st9`)*

### Stage 3: Soft Computing (`lib/experiments/sc/`) — 6 / 6 Implemented
- [x] ✅ **SC-1** — McCulloch-Pitts Neuron and Perceptron Learning
- [x] ✅ **SC-2** — Activation Function Explorer
- [x] ✅ **SC-3** — Hebbian Learning and ADALINE Delta Rule
- [x] ✅ **SC-4** — Neural Network Training and Backpropagation
- [x] ✅ **SC-5** — Kohonen Self-Organizing Maps and Competitive Learning
- [x] ✅ **SC-6** — Hopfield Network and Bidirectional Associative Memory

### Stage 4: Machine Learning (`lib/experiments/ml/`) — 11 / 11 Implemented
- [x] ✅ **ML-1** — Decision Tree Visualization and Overfitting
- [x] ✅ **ML-2** — K-Nearest Neighbors
- [x] ✅ **ML-3** — K-Means Clustering
- [x] ✅ **ML-4** — Model Evaluation and Cross-Validation
- [x] ✅ **ML-5** — Principal Component Analysis
- [x] ✅ **ML-6** — Missing Data Imputation
- [x] ✅ **ML-7** — Anomaly Detection
- [x] ✅ **ML-8** — Logistic Regression
- [x] ✅ **ML-9** — Support Vector Machine
- [x] ✅ **ML-10** — Random Forest
- [x] ✅ **ML-11** — Ensemble Learning

### Stage 5: Deep Learning (`lib/experiments/dl/`) — 9 / 9 Implemented
- [x] ✅ **DL-1** — Activation Function Explorer
- [x] ✅ **DL-2** — Neural Network Training and Backpropagation
- [x] ✅ **DL-3** — Optimizers and Learning Rate Comparison
- [x] ✅ **DL-4** — Overfitting and Regularization
- [x] ✅ **DL-5** — CNN Feature Map Visualization
- [x] ✅ **DL-6** — Attention Mechanism Visualizer
- [x] ✅ **DL-7** — CNN Image Classification
- [x] ✅ **DL-8** — Inception-ResNet Feature Visualization *(precomputed)*
- [x] ✅ **DL-9** — Transformer Attention Mechanism Visualizer

### Stage 6: Artificial Intelligence (`lib/experiments/ai/`) — 8 / 8 Implemented
- [x] ✅ **AI-1** — Search Algorithms Visualizer: BFS, DFS and A*
- [x] ✅ **AI-2** — Constraint Satisfaction Problems
- [x] ✅ **AI-3** — Fuzzy Logic Simulator
- [x] ✅ **AI-4** — Genetic Algorithm and Traveling Salesperson Problem
- [x] ✅ **AI-5** — Reinforcement Learning: Q-learning Gridworld
- [x] ✅ **AI-6** — Optical Character Recognition (OCR) *(aligned to website `OcrSim.tsx`)*
- [x] ✅ **AI-7** — Pose Estimation (PoseNet) *(aligned to website `Pose.tsx`)*
- [x] ✅ **AI-8** — Object Detection with YOLO *(aligned to website `YoloSim.tsx`)*

---

## 6. Missing Website Files Rule (For Agents)
> **If the reference website files are missing or pending** (i.e., `components/simulations/` or `lib/experiments.ts` is not found), **do not proceed or improvise** — reply with nothing but a message asking the user to place the `AI-DL-Virtual-Lab` website code (checked out on the `complete-project` branch) in the expected full directory path for the current environment (by default, the sibling directory `<workspace-parent>/AI-DL-Virtual-Lab` next to this repository, resolved as an absolute path).
