# AI & Deep Learning Virtual Lab — Flutter App

Official mobile application for the **AI & Deep Learning Virtual Lab**, developed at **Sardar Patel Institute of Technology (S.P.I.T.), Mumbai**.

This cross-platform Flutter app provides interactive, self-paced simulations, curriculum notes, diagrams, and assessments mirroring the [AI-DL Virtual Lab](https://github.com/aryakadam0309-debug/AI-DL-Virtual-Lab) web platform.

---

## Overview

- **47 Interactive Experiments** across **6 Learning Stages**:
  1. **Mathematics (`MA-1`–`MA-6`)** — Linear Algebra, Numerical Methods, Gradient Descent, Eigenvalues, Optimization, Backpropagation
  2. **Statistics (`ST-1`–`ST-9`)** — Distributions, CLT, Hypothesis Testing, Bootstrap, Bayesian Inference, Quality Control, DoE, Time Series, Regression
  3. **Soft Computing (`SC-1`–`SC-6`)** — Perceptron, Activations, Hebbian/ADALINE, Backprop NN, Kohonen SOM, Hopfield/BAM
  4. **Machine Learning (`ML-1`–`ML-11`)** — Decision Trees, KNN, K-Means, Cross-Validation, PCA, Imputation, Anomaly Detection, Logistic Regression, SVM, Random Forest, Ensembles
  5. **Deep Learning (`DL-1`–`DL-7`)** — Optimizers, Regularization, Autoencoders, CNN Feature Maps, CNN Classification, Inception-ResNet, Attention
  6. **Artificial Intelligence (`AI-1`–`AI-8`)** — Search (BFS/DFS/A*), CSP, Fuzzy Logic, Genetic Algorithms, Q-Learning, OCR, Pose Estimation, YOLO
- **7-Step Guided Lab Flow:** Aim → Theory (with native vector diagrams) → Pre-test → Procedure → Interactive Simulation → Post-test → References
- **On-Device Inference:** Bundled TensorFlow Lite models (`tflite_flutter`) for Deep Learning labs
- **Supabase Integration:** Email & password authentication, user profiles, and live faculty/team directory
- **Mobile-First UI:** Responsive down to `320×568` viewports

---

## Getting Started

### Prerequisites
- Flutter SDK (`3.x` / Dart `3.x`)
- Android Studio / Xcode (for running on emulators or physical devices)

### Setup & Run
```bash
cd aidl_vlab
flutter pub get
flutter run
```

### Verification & Build
```bash
cd aidl_vlab
flutter analyze
flutter test
flutter build apk --release
```

---

## Project Structure

```text
aidl_vlab/
├── assets/          # Bundled TFLite models and sample datasets
├── lib/
│   ├── config/      # Supabase configuration
│   ├── data/        # Models, stages, and experiment registry
│   ├── experiments/ # Modular lab implementations (ma, st, sc, ml, dl, ai)
│   ├── screens/     # App navigation, lab runner, auth, profile, and info screens
│   ├── services/    # Auth and TFLite services
│   ├── sims/        # Shared simulation UI primitives
│   ├── state/       # Local progress and app state
│   └── widgets/     # Reusable UI components and native theory diagrams
└── test/            # Unit, widget, layout, and parity tests (399 passing)
```

For detailed module-by-module tracking, see [status.md](status.md).

---

## Institution

**Sardar Patel Institute of Technology (S.P.I.T.)**  
Department of Computer Science and Engineering — AI & Deep Learning Virtual Lab Initiative  
Mumbai, India
