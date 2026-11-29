# GroundSense ML Backend API

FastAPI service serving the Scikit-Learn **Random Forest Water Quality Classifier** (`water_quality_model.pkl`).

---

## 1. Project Structure

```text
backend/
├── api/
│   └── index.py            # Entry point for Vercel Serverless
├── model/
│   ├── water_quality_model.pkl   # Serialized Scikit-learn Pipeline
│   └── model_metadata.json       # Feature order & performance metrics
├── Dockerfile              # Docker container for Render / Railway / Cloud Run
├── main.py                 # FastAPI application & REST endpoints
├── requirements.txt        # Python dependencies
├── vercel.json             # Vercel serverless deployment configuration
└── README.md
```

---

## 2. Running Locally

### Step 1: Install dependencies
```bash
cd backend
python -m venv venv
# On Windows:
venv\Scripts\activate
# On Linux/macOS:
source venv/bin/activate

pip install -r requirements.txt
```

### Step 2: Start the FastAPI Server
```bash
python main.py
```
Or with uvicorn directly:
```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The API will be live at:
- **Interactive Swagger Docs**: `http://localhost:8000/docs`
- **Health Check**: `http://localhost:8000/health`

---

## 3. API Endpoints

### A. Health & Model Info
`GET /health`
```json
{
  "status": "online",
  "service": "GroundSense ML API",
  "model_loaded": true,
  "model_name": "Random Forest",
  "test_metrics": { "Accuracy": 0.98 },
  "feature_order": ["pH", "TDS (mg/L)", "Temp (°C)"],
  "classes": ["Marginal", "Suitable", "Unsuitable"]
}
```

### B. Live Telemetry Water Quality Prediction
`POST /predict`
```json
{
  "ph": 7.45,
  "tds": 490.0,
  "temp": 29.5
}
```
**Response**:
```json
{
  "water_quality": "Safe",
  "raw_category": "Suitable",
  "probabilities": {
    "Safe": 0.66,
    "Moderate": 0.34,
    "Unsafe": 0.0
  },
  "confidence": 0.66,
  "model_name": "Random Forest",
  "features": {
    "pH": 7.45,
    "TDS (mg/L)": 490.0,
    "Temp (°C)": 29.5
  },
  "insight": "Classified by Scikit-Learn Random Forest model as Safe with 66% confidence."
}
```

### C. +1 km Spatial Dispersion Estimation
`POST /predict-spatial`
```json
{
  "start_lat": 25.4304,
  "start_lng": 68.2809,
  "ph": 7.45,
  "tds": 490.0,
  "temp": 29.5,
  "bearing_deg": 90.0,
  "distance_km": 1.0
}
```
**Response**:
```json
{
  "start_gps": { "lat": 25.4304, "lon": 68.2809 },
  "target_gps_1km": { "lat": 25.4304, "lon": 68.290858 },
  "bearing_deg": 90.0,
  "water_quality": "Moderate",
  "TDS_mg_L": 532.31,
  "pH": 7.14,
  "Temperature_C": 30.05,
  "probabilities": {
    "Moderate": 0.54,
    "Safe": 0.4567,
    "Unsafe": 0.0033
  }
}
```

---

## 4. Deploying to Vercel

Vercel provides free serverless hosting for Python apps via `@vercel/python`.

### Prerequisites
1. Install Vercel CLI:
   ```bash
   npm install -g vercel
   ```
2. Make sure you have a free [Vercel](https://vercel.com) account.

### Deploy Steps
1. Navigate into the `backend` folder:
   ```bash
   cd backend
   ```
2. Log in and deploy:
   ```bash
   vercel
   ```
3. Follow the CLI prompts:
   - *Set up and deploy?* **Y**
   - *Which scope?* Select your account
   - *Link to existing project?* **N**
   - *Project name?* `groundsense-ml-api`
   - *Directory?* `./` (press enter)
4. For production release:
   ```bash
   vercel --prod
   ```
5. Vercel will output your live URL (e.g., `https://groundsense-ml-api.vercel.app`).
6. Paste this URL into the Flutter app in `lib/core/ml/ml_api_service.dart`!

> **Note on Vercel vs Render/Railway for ML**:
> Vercel Serverless has a 250MB uncompressed limit and cold start latency on Python ML libraries (`scikit-learn` + `scipy` + `numpy`).
> If you experience bundle size warnings on Vercel, **Render.com** or **Railway.app** are 100% free, take 1 click to deploy via Git, and keep the FastAPI process running permanently without cold starts!
