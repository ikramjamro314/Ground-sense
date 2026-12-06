# GroundSense

**GroundSense** is a cross-platform Flutter and IoT groundwater quality and salinity monitoring system designed for field operators and agricultural decision-makers. It integrates **ESP32 Bluetooth Low Energy (BLE)** sensor nodes, **offline-first SQLite + Firebase Realtime Database** synchronization, **hybrid on-device & cloud Random Forest ML classification**, **OpenStreetMap GIS visualization**, and **WAPDA/PCRWR + FAO/WHO irrigation advisory tools**.

---

## Key Features

### 1. ESP32 BLE Sensor Telemetry

- Scans, pairs, and streams live groundwater readings from `GS-XXX` ESP32 sensor nodes using `flutter_blue_plus`.
- Parses multiple incoming payload formats (`JSON`, `CSV`, `Key-Value`, and plain text) for **Electrical Conductivity (EC, mS/cm)**, **pH**, **Total Dissolved Solids / Salinity (TDS, mg/L)**, **Temperature (°C)**, **GPS coordinates**, and **Site Name**.
- Validates and clamps sensor values against physical bounds (`SecurityUtils`) to prevent NaN, overflow, or tampered telemetry.

### 2. Hybrid On-Device & Cloud ML Classification

- **Random Forest Classifier** trained on `pH`, `TDS (mg/L)`, and `Temp (°C)` to classify water into `Suitable` (_Safe_), `Marginal` (_Moderate_), and `Unsuitable` (_Unsafe_) with **98% test accuracy** (`Model/model_metadata.json`).
- **Cloud API (`POST /predict` & `POST /predict-spatial`)**: FastAPI service (`backend/main.py`) serving the serialized Scikit-Learn pipeline (`water_quality_model.pkl`) and estimating **+1 km spatial aquifer dispersion**.
- **Offline On-Device Fallback**: The Random Forest ensemble is exported to `assets/models/water_quality_model.json` and evaluated directly in Dart (`WaterQualityMlModel`) when offline.

### 3. Agricultural Decision Engine & Salinity Guidelines

- Implements **Pakistan WAPDA/PCRWR** and **FAO/WHO** water quality thresholds (`SalinityThresholds`).
- **4-Tier Agricultural Suitability Grading**: Classifies samples into _Excellent_, _Good_, _Marginal_, and _Unsuitable_ with crop and soil-management guidance.
- **Canal & Tubewell Blending Calculator**: Computes safe mixing ratios between low-TDS canal water and saline tubewell water, alongside cyclic irrigation advice.
- **Aquifer Recovery Estimator**: Tracks TDS trends over time to estimate recovery timelines toward safer thresholds.

### 4. Offline-First Field Sampling & Sync

- Field operators can capture, preview, and queue `GroundSample` records locally in **SQLite** (`sqflite`) when working in areas without cellular coverage.
- Automatically syncs pending samples to **Firebase Realtime Database** once network connectivity is restored (`connectivity_plus`).

### 5. Interactive Dashboard, GIS Map & Role-Based Access

- **Role-Based Authentication**: Firebase Auth supporting `operator` and `viewer` roles with guarded `GoRouter` navigation.
- **Multi-View Dashboard**: Includes Overview (water health gauge, summary stats, ML quality distribution), Readings (telemetry trend charts via `fl_chart`), Field Map (`flutter_map` with OpenStreetMap tiles & Pakistan regional geofencing), Criteria (thresholds & legends), and Operator Profile.

---

## Repository Structure

```text
groundsense/
├── lib/
│   ├── app/                  # App entry, Material theme, GoRouter auth guards
│   ├── core/
│   │   ├── constants/        # Colors, strings, WAPDA/FAO salinity thresholds & geofence bounds
│   │   ├── ml/               # On-device Random Forest JSON evaluator & FastAPI client
│   │   ├── models/           # WaterSource, WaterSuitabilityGrade
│   │   ├── providers/        # Connectivity state provider
│   │   ├── utils/            # SalinityClassifier, WaterDecisionEngine, SecurityUtils
│   │   └── widgets/          # Shared core UI components
│   ├── data/                 # Data models (LocationReading) & WaterQualityRepository
│   ├── domain/               # Domain entities (WaterLocation)
│   ├── features/
│   │   ├── auth/             # Welcome, Operator Login, Firebase Auth & UserRole
│   │   ├── ble/              # ESP32 BLE scanner, permissions, payload parser & modals
│   │   ├── dashboard/        # Overview, Readings, Map, Criteria, Profile & ML/blending cards
│   │   ├── map/              # Full-screen GIS map & custom salinity markers
│   │   ├── onboarding/       # Onboarding flow
│   │   └── samples/          # Sample preview, SQLite local queue & Firebase RTDB sync
│   └── main.dart             # App bootstrap (ML asset load, Firebase & RTDB persistence)
├── backend/
│   ├── api/index.py          # Vercel serverless entrypoint
│   ├── model/                # water_quality_model.pkl & model_metadata.json
│   ├── main.py               # FastAPI server (/health, /predict, /predict-spatial)
│   ├── Dockerfile            # Container config (Render / Railway / Cloud Run)
│   ├── render.yaml           # Render deployment spec
│   ├── vercel.json           # Vercel deployment config
│   └── requirements.txt      # Python dependencies
├── Model/
│   ├── improved_water_quality_ml_training_dataset_updated.ipynb  # Model training notebook
│   ├── export_model_to_json.py                                   # Exports RF trees to JSON for Flutter
│   ├── water_quality_model.pkl
│   └── model_metadata.json
├── assets/
│   ├── models/water_quality_model.json  # Bundled on-device Random Forest trees
│   ├── svg/water_drop.svg
│   └── logo.jpg
└── test/                     # Unit & widget tests (ML, classifier, security, BLE, auth, samples)
```

---

## Tech Stack

- **Frontend / Mobile:** Flutter (Dart `^3.11.5`), Riverpod (`flutter_riverpod`), `go_router`, `flutter_map`, `fl_chart`, `flutter_blue_plus`, `sqflite`, `connectivity_plus`
- **Backend / Cloud:** Firebase Authentication, Firebase Realtime Database (with offline persistence), Python FastAPI + Uvicorn + Pydantic
- **Machine Learning:** Scikit-Learn Random Forest (`joblib`, `pandas`), custom Dart decision-tree traversal for offline inference

---

## Getting Started

### 1. Flutter App

```bash
flutter pub get
flutter run
```

### 2. ML Backend API (Optional for Local Inference)

The Flutter app connects to the deployed ML API by default and falls back to the bundled on-device Random Forest model if unreachable. To run the FastAPI server locally:

```bash
cd backend
python -m venv venv
# Windows: venv\Scripts\activate
# macOS/Linux: source venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

API docs are available at `http://localhost:8000/docs`.

---

## Testing

Run the unit and widget test suite:

```bash
flutter test
```

Test coverage includes `water_quality_ml_model_test.dart`, `salinity_classifier_test.dart`, `water_decision_engine_test.dart`, `security_utils_test.dart`, `esp32_ble_test.dart`, `sample_queue_test.dart`, `auth_roles_test.dart`, `auth_screens_test.dart`, `cached_water_quality_repository_test.dart`, and `dashboard_widgets_test.dart`.
