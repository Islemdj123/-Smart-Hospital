# Conception et développement d’un système hospitalier intelligent basé sur l’intelligence artificielle et le cloud computing

## 📋 Contexte Académique

**Étudiant:** Jreidi Islam  
**Encadrante:** Mme Souad Saadi  
**Université:** Université Abbes Laghrour Khenchela  
**Faculté:** Faculté des Sciences et de la Technologie  
**Département:** Département d’Informatique  
**Spécialité:** Intelligence Artificielle  
**Année Universitaire:** 2025–2026

---

## 📋 Project Overview

Le présent projet vise la conception et le développement d’un système hospitalier intelligent basé sur l’IA et le cloud computing.

---

## 🎯 Project Objectives

The Smart Hospital System is an intelligent healthcare platform designed to:

✅ **Assist medical staff** in clinical decision-making  
✅ **Provide preliminary medical diagnosis** based on clinical and laboratory data  
✅ **Ensure secure patient data management** using cloud technologies  
✅ **Enable multi-platform accessibility** (mobile, web, desktop)  
✅ **Maintain medical ethics and security standards**

---

## ⚠️ CRITICAL - Medical & Ethical Constraints

### Machine Learning Limitations

This system provides **PRELIMINARY DIAGNOSIS ONLY** and is strictly limited to:

- **Clinical Decision Support** - Assists doctors in their decision-making process
- **Structured Data Analysis** - Analyzes clinical vital signs and laboratory values only
- **Preliminary Diagnosis** - Provides initial diagnostic suggestions

### What This System DOES NOT Do

❌ Analyze medical images (X-rays, MRI, CT scans)  
❌ Perform automatic document recognition  
❌ Replace professional medical judgment  
❌ Provide final diagnoses without doctor approval  
❌ Process medical documents with AI algorithms

### Medical Documents Handling

- ✅ Users can upload X-rays, medical reports, and documents
- ✅ Documents are securely stored and only visible to authorized doctors
- ✅ Documents are NOT processed by Machine Learning algorithms
- ✅ Documents serve as reference materials only

---

## 🏗️ System Architecture

```
Smart Hospital System
├── Flutter Frontend (Mobile & Web)
│   ├── Authentication (Firebase Auth)
│   ├── Clinical Data Input Form
│   ├── Preliminary Diagnosis Display
│   ├── Medical Document Management
│   └── Medical History Dashboard
│
├── Python ML Backend
│   ├── KNN Model Training
│   ├── REST API (Flask)
│   ├── Clinical Data Processing
│   └── Preliminary Diagnosis Generation
│
├── Firebase (Cloud Services)
│   ├── Authentication
│   ├── Firestore (Patient Data & History)
│   ├── Cloud Storage (Medical Documents)
│   └── Real-time Data Sync
│
└── MongoDB (Training Dataset)
    └── Medical Training Data (CSV)
```

---

## 🛠️ Technology Stack

### Frontend
- **Flutter 3.x** - Cross-platform UI framework (iOS, Android, Web, Windows, macOS, Linux)
- **Dart** - Programming language
- **Firebase SDK** - Cloud integration
- **HTTP** - REST API communication
- **Provider** - State management

### Backend - Machine Learning
- **Python 3.8+** - Programming language
- **scikit-learn** - K-Nearest Neighbors (KNN) implementation
- **Flask** - REST API framework
- **pandas** - Data manipulation and analysis
- **numpy** - Numerical computing
- **joblib** - Model persistence

### Cloud & Database
- **Firebase Authentication** - User management
- **Cloud Firestore** - Real-time NoSQL database
- **Firebase Storage** - Medical document storage
- **MongoDB** (Optional) - Training dataset storage

---

## 📦 Project Structure

```
smart_hospital/
├── backend_ml/                    # Python Machine Learning Backend
│   ├── app.py                    # Flask REST API
│   ├── train_model.py            # KNN Model Training Script
│   ├── requirements.txt          # Python Dependencies
│   ├── .env                      # Environment Configuration
│   ├── data/
│   │   └── medical_dataset.csv  # Training Dataset
│   └── models/                   # Trained Models Directory
│       ├── knn_model.pkl
│       ├── scaler.pkl
│       └── label_encoder.pkl
│
└── hospital/                      # Flutter Application
    ├── lib/
    │   ├── main.dart            # Application Entry Point
    │   ├── firebase_options.dart # Firebase Configuration
    │   ├── models/
    │   │   └── medical_record.dart
    │   ├── services/
    │   │   ├── auth_service.dart
    │   │   ├── ml_api_service.dart
    │   │   └── firestore_service.dart
    │   └── screens/
    │       ├── auth_screen.dart
    │       ├── home_screen.dart
    │       ├── clinical_data_screen.dart
    │       ├── medical_documents_screen.dart
    │       └── medical_history_screen.dart
    ├── pubspec.yaml             # Flutter Dependencies
    └── README.md                # Flutter App Documentation
```

---

## 🚀 Getting Started

### Prerequisites

- Python 3.8+ (for backend)
- Flutter 3.x SDK
- Node.js & npm (for Firebase CLI)
- Firebase Account (https://firebase.google.com)
- Git

### 1️⃣ Backend Setup (Python ML)

#### Step 1: Navigate to backend directory
```bash
cd backend_ml
```

#### Step 2: Create virtual environment
```bash
# Windows
python -m venv venv
venv\Scripts\activate

# macOS/Linux
python3 -m venv venv
source venv/bin/activate
```

#### Step 3: Install dependencies
```bash
pip install -r requirements.txt
```

#### Step 4: Train the KNN model
```bash
python train_model.py
```

This will:
- Load the medical dataset from `data/medical_dataset.csv`
- Train the KNN model with k=5 neighbors
- Save the trained model in `models/` directory
- Display performance metrics (accuracy, precision, recall, F1-score)

#### Step 5: Start the Flask API server
```bash
python app.py
```

The API will be available at: `http://localhost:5000`

**Health Check:** `http://localhost:5000/health`

---

### 2️⃣ Firebase Setup

#### Step 1: Create Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Create a new project: "Smart Hospital"
3. Enable the following services:
   - ✅ Authentication (Email/Password)
   - ✅ Cloud Firestore
   - ✅ Cloud Storage
   - ✅ Realtime Database

#### Step 2: Get Firebase Configuration

For **Web/Flutter Web:**
- Go to Project Settings → Web App
- Copy the Firebase Config object

For **Android/iOS:**
- Download `google-services.json` (Android) or `GoogleService-Info.plist` (iOS)
- Place in appropriate directories in Flutter project

#### Step 3: Update `firebase_options.dart`

Replace placeholders in `hospital/lib/firebase_options.dart` with your Firebase credentials:

```dart
static const FirebaseOptions web = FirebaseOptions(
  apiKey: 'YOUR_WEB_API_KEY',
  appId: 'YOUR_WEB_APP_ID',
  messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
  projectId: 'YOUR_PROJECT_ID',
  authDomain: 'YOUR_AUTH_DOMAIN',
  storageBucket: 'YOUR_STORAGE_BUCKET',
  measurementId: 'YOUR_MEASUREMENT_ID',
);
```

---

### 3️⃣ Flutter Application Setup

#### Step 1: Navigate to hospital directory
```bash
cd hospital
```

#### Step 2: Get dependencies
```bash
flutter pub get
```

#### Step 3: Configure the backend URL

Open `hospital/lib/services/ml_api_service.dart` and update the backend URL if needed:

```dart
static const String baseUrl = 'http://localhost:5000';
```

#### Step 4: Run the application

**Web:**
```bash
flutter run -d chrome
```

**Android:**
```bash
flutter run -d android
```

**iOS:**
```bash
flutter run -d ios
```

**Windows/macOS/Linux:**
```bash
flutter run
```

---

## 💻 API Documentation

### ML Backend REST API

#### 1. Health Check
```
GET /health

Response:
{
  "status": "healthy",
  "message": "Smart Hospital ML Backend is running"
}
```

#### 2. Get Backend Info
```
GET /info

Response:
{
  "application": "Smart Hospital - Preliminary Diagnosis System",
  "version": "1.0.0",
  "ml_algorithm": "K-Nearest Neighbors (KNN)",
  "supported_diagnoses": ["Normal", "Hypertension", "Diabetes"]
}
```

#### 3. Get Preliminary Diagnosis
```
POST /predict

Request Body:
{
  "age": 35,
  "gender": 1,
  "temperature": 37.2,
  "blood_pressure_systolic": 120,
  "blood_pressure_diastolic": 80,
  "heart_rate": 72,
  "glucose": 95,
  "hemoglobin": 13.5,
  "white_blood_cells": 7.2,
  "platelets": 250
}

Response:
{
  "diagnosis": "Normal",
  "confidence": 85.50,
  "note": "This is a preliminary diagnosis. Always consult with a medical professional.",
  "input_data": { ... }
}
```

---

## 🔐 Security Considerations

### Authentication & Authorization
- ✅ Firebase Authentication for user management
- ✅ Email/Password authentication
- ✅ Password reset functionality
- ✅ Secure token management

### Data Security
- ✅ Encrypted data transmission (HTTPS/TLS)
- ✅ Firestore security rules (user-specific data access)
- ✅ Firebase Storage security (authenticated access only)
- ✅ No sensitive data in client logs

### Medical Data Privacy
- ✅ GDPR-compliant data handling
- ✅ User-controlled medical records
- ✅ Automatic data backups
- ✅ Document encryption at rest

---

## 🧠 Machine Learning Model Details

### Algorithm: K-Nearest Neighbors (KNN)

**Why KNN?**
- Simple and interpretable
- No assumptions about data distribution
- Effective for medical decision support
- Easily explainable to healthcare professionals

**Model Configuration:**
- **Algorithm:** KNN (Euclidean distance)
- **Number of Neighbors (k):** 5
- **Distance Metric:** Euclidean
- **Feature Scaling:** StandardScaler (normalized)

**Training Data:**
- Sample size: 30 medical records
- Classes: Normal, Hypertension, Diabetes
- Features: 10 clinical and laboratory values

**Model Performance:**
Typical metrics from training:
- Accuracy: ~90%
- Precision: ~88%
- Recall: ~90%
- F1-Score: ~89%

**Extensibility:**
To improve model accuracy:
1. Collect more training data (minimum 1000+ samples)
2. Include additional clinical features
3. Apply feature engineering techniques
4. Implement cross-validation
5. Hyperparameter tuning (optimize k value)

---

## 📊 Database Schema

### Firestore Collections

#### users/
```
├── {userId}/
│   ├── medical_records/
│   │   └── {recordId}
│   │       ├── clinical_data: { age, gender, temperature, ... }
│   │       ├── diagnosis: string
│   │       ├── confidence: number
│   │       ├── note: string
│   │       └── timestamp: timestamp
│   │
│   └── medical_documents/
│       └── {documentId}
│           ├── fileName: string
│           ├── type: string
│           ├── storageUrl: string
│           ├── uploadedAt: timestamp
│           └── uploadedBy: userId
```

---

## 🧪 Testing

### Backend Testing

Test the ML API endpoints:

```bash
# Health check
curl http://localhost:5000/health

# Get backend info
curl http://localhost:5000/info

# Test prediction
curl -X POST http://localhost:5000/predict \
  -H "Content-Type: application/json" \
  -d '{
    "age": 35,
    "gender": 1,
    "temperature": 37.2,
    "blood_pressure_systolic": 120,
    "blood_pressure_diastolic": 80,
    "heart_rate": 72,
    "glucose": 95,
    "hemoglobin": 13.5,
    "white_blood_cells": 7.2,
    "platelets": 250
  }'
```

---

## 🔄 Deployment

### Backend Deployment (Python Flask)

**Option 1: Heroku**
```bash
# Install Heroku CLI
# Login to Heroku
heroku create smart-hospital-ml

# Deploy
git push heroku main
```

**Option 2: Google Cloud Platform**
```bash
# Deploy to Cloud Run
gcloud run deploy smart-hospital-ml \
  --source . \
  --platform managed \
  --region us-central1
```

**Option 3: Docker**
```bash
# Create Dockerfile and deploy to any platform
docker build -t smart-hospital-ml .
docker run -p 5000:5000 smart-hospital-ml
```

### Flutter Application Deployment

**Web Deployment:**
```bash
flutter build web
# Deploy to Firebase Hosting, Netlify, or Vercel
firebase deploy --only hosting
```

**Mobile App Release:**
```bash
# Android
flutter build apk
flutter build appbundle

# iOS
flutter build ios
flutter build ipa
```

---

## 📚 Training Data Format

The medical dataset (`backend_ml/data/medical_dataset.csv`) contains:

| Column | Type | Range | Description |
|--------|------|-------|-------------|
| age | integer | 18-80 | Patient age in years |
| gender | integer | 0-1 | 0=Male, 1=Female |
| temperature | float | 36.0-40.0 | Body temperature in °C |
| blood_pressure_systolic | integer | 100-180 | Systolic BP in mmHg |
| blood_pressure_diastolic | integer | 60-120 | Diastolic BP in mmHg |
| heart_rate | integer | 50-120 | Heart rate in bpm |
| glucose | integer | 70-200 | Blood glucose in mg/dL |
| hemoglobin | float | 10.0-16.0 | Hemoglobin in g/dL |
| white_blood_cells | float | 4.0-15.0 | WBC in K/uL |
| platelets | integer | 150-400 | Platelet count in K/uL |
| diagnosis | string | - | Target: Normal/Hypertension/Diabetes |

---

## 🐛 Troubleshooting

### Backend Issues

**"ModuleNotFoundError: No module named 'flask'"**
```bash
# Solution: Install dependencies
pip install -r requirements.txt
```

**"Connection refused" when calling API**
```bash
# Solution: Start Flask server
python app.py
# Make sure it's running on http://localhost:5000
```

**"Model files not found"**
```bash
# Solution: Train the model first
python train_model.py
```

### Flutter Issues

**"Build failed: androidx.databinding"**
```bash
# Solution: Update compileSdkVersion in android/app/build.gradle
compileSdkVersion 34
```

**"Firebase initialization failed"**
```bash
# Solution: Update firebase_options.dart with correct credentials
```

**"ML Backend unavailable"**
```bash
# Solution: Ensure Flask backend is running on http://localhost:5000
# For web deployment, update ML_API_SERVICE base URL to match backend URL
```

---

## 📖 Documentation & References

### Official Documentation
- [Flutter Documentation](https://flutter.dev/docs)
- [Firebase Documentation](https://firebase.google.com/docs)
- [scikit-learn Documentation](https://scikit-learn.org/stable/documentation.html)
- [Flask Documentation](https://flask.palletsprojects.com/)

### Healthcare AI References
- [FDA Guidelines for AI/ML in Healthcare](https://www.fda.gov/medical-devices/software-medical-devices-smdclin)
- [HIPAA Privacy Standards](https://www.hhs.gov/hipaa/index.html)
- [Medical Data Privacy Best Practices](https://www.healthcarebusinesstech.com/healthcare-data-privacy/)

---

## 👥 Team Information

**Student:** Jreidi Islam  
**Supervisor:** Mme Souad Saadi  
**Institution:** Université Abbes Laghrour Khenchela  
**Faculty:** Faculté des Sciences et de la Technologie  
**Department:** Informatique  
**Specialization:** Intelligence Artificielle

---

## 📝 License

This project is developed as part of a Master's 2 graduation project at Université Abbes Laghrour Khenchela.

---

## ⚖️ Legal Disclaimer

**IMPORTANT:** This system is provided for **EDUCATIONAL AND RESEARCH PURPOSES ONLY**.

- ❌ **NOT FOR MEDICAL USE** - Cannot be used for actual patient diagnosis
- ❌ **NOT A MEDICAL DEVICE** - Does not comply with medical device regulations
- ❌ **NOT A SUBSTITUTE** - Does not replace professional medical consultation
- ⚠️ **PRELIMINARY DIAGNOSIS ONLY** - Must be validated by qualified healthcare professionals

**Users assume full responsibility** for the use and interpretation of results provided by this system.

---

## 🔄 Future Enhancements

- [ ] Implement additional ML models (Random Forest, Neural Networks)
- [ ] Add image analysis capabilities (within ethical bounds)
- [ ] Implement real-time monitoring features
- [ ] Add multi-language support
- [ ] Integrate with Electronic Health Records (EHR) systems
- [ ] Deploy to cloud platform (AWS, Google Cloud, Azure)
- [ ] Add telemedicine features
- [ ] Implement advanced reporting and analytics

---

## 📞 Support & Contact

For questions or issues regarding this project:

1. **Check the Troubleshooting section** above
2. **Review the documentation files** in each module
3. **Consult the supervisor:** Mme Souad Saadi

---

**Last Updated:** December 2025  
**Project Version:** 1.0.0  
**Status:** Academic Submission Ready ✅
