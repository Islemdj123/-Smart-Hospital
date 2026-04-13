# Smart Hospital System - Complete Setup Guide

## 📋 Quick Start Checklist

- [ ] Install Python 3.8+
- [ ] Install Flutter SDK
- [ ] Install Git
- [ ] Create Firebase Project
- [ ] Set up Backend (Python/Flask)
- [ ] Set up Firebase Configuration
- [ ] Set up Flutter Application
- [ ] Run and Test

---

## 🔧 Detailed Setup Instructions

### Step 1: Clone/Initialize Project

```bash
# Navigate to your projects folder
cd ~/Documents

# Verify smart_hospital folder exists
cd smart_hospital
```

---

### Step 2: Python Backend Setup

#### 2.1 Windows Setup

```bash
# Navigate to backend folder
cd backend_ml

# Create virtual environment
python -m venv venv

# Activate virtual environment
venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Verify installation
pip list
```

#### 2.2 macOS/Linux Setup

```bash
# Navigate to backend folder
cd backend_ml

# Create virtual environment
python3 -m venv venv

# Activate virtual environment
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Verify installation
pip list
```

#### 2.3 Training the ML Model

```bash
# Make sure you're in backend_ml directory and venv is activated

# Run training script
python train_model.py

# Expected output:
# - Dataset shape printed
# - Class distribution shown
# - Model training progress
# - Performance metrics (Accuracy, Precision, Recall, F1-Score)
# - Models saved in models/ directory
```

#### 2.4 Starting the Flask Backend

```bash
# Make sure venv is activated and you're in backend_ml directory

python app.py

# You should see:
# * Running on http://127.0.0.1:5000
# * Debug mode: off

# Keep this terminal open! The backend must be running.
```

#### 2.5 Test Backend (in a new terminal)

```bash
# Test health check
curl http://localhost:5000/health

# Expected response:
# {"status":"healthy","message":"Smart Hospital ML Backend is running"}

# Test model info
curl http://localhost:5000/info
```

---

### Step 3: Firebase Configuration

#### 3.1 Create Firebase Project

1. Visit [Firebase Console](https://console.firebase.google.com)
2. Click "Create Project"
3. Project Name: `Smart Hospital`
4. Continue through setup wizard
5. Create project

#### 3.2 Enable Required Services

In Firebase Console:

1. **Authentication**
   - Go to Authentication → Sign-in method
   - Enable "Email/Password"

2. **Cloud Firestore**
   - Go to Firestore Database
   - Create Database (Start in test mode for development)
   - Select region: `us-central1` (or closest to you)

3. **Cloud Storage**
   - Go to Storage
   - Create Bucket (use defaults)

#### 3.3 Get Firebase Web Credentials

1. Go to Project Settings (gear icon)
2. Click on your web app (or add one if needed)
3. Copy the Firebase Config object:

```javascript
{
  "apiKey": "AIzaSy...",
  "authDomain": "smart-hospital-xxx.firebaseapp.com",
  "projectId": "smart-hospital-xxx",
  "storageBucket": "smart-hospital-xxx.appspot.com",
  "messagingSenderId": "123456789",
  "appId": "1:123456789:web:abc123...",
  "measurementId": "G-ABC123XYZ"
}
```

#### 3.4 Update Firebase Options

Open `hospital/lib/firebase_options.dart`:

Replace the placeholders with your credentials:

```dart
static const FirebaseOptions web = FirebaseOptions(
  apiKey: 'AIzaSy...',                              // from config
  appId: '1:123456789:web:abc123...',              // from config
  messagingSenderId: '123456789',                   // from config
  projectId: 'smart-hospital-xxx',                 // from config
  authDomain: 'smart-hospital-xxx.firebaseapp.com',// from config
  storageBucket: 'smart-hospital-xxx.appspot.com', // from config
  measurementId: 'G-ABC123XYZ',                    // from config
);
```

---

### Step 4: Flutter Setup

#### 4.1 Check Flutter Installation

```bash
# Verify Flutter is installed
flutter --version

# Expected: Flutter 3.x or higher

# Check environment
flutter doctor

# All items should have checkmarks (✓)
```

#### 4.2 Get Flutter Dependencies

```bash
# Navigate to Flutter project
cd hospital

# Get packages
flutter pub get

# Expected: [✓] All dependencies resolved
```

#### 4.3 Update Flutter Version (if needed)

```bash
# Check minimum SDK requirement
cat pubspec.yaml | grep "sdk:"

# If needed, upgrade Flutter
flutter upgrade
```

#### 4.4 Configure Platform-Specific Settings

**For Web:**
```bash
# No additional setup needed
```

**For Android:**
1. Download `google-services.json` from Firebase Console
2. Place in `hospital/android/app/`

**For iOS:**
1. Download `GoogleService-Info.plist` from Firebase Console
2. Place in `hospital/ios/Runner/` using Xcode

---

### Step 5: Run the Application

#### 5.1 Run on Web (Easiest for Testing)

**Terminal 1 - Backend (keep running):**
```bash
cd backend_ml
source venv/bin/activate  # Windows: venv\Scripts\activate
python app.py
```

**Terminal 2 - Flutter App:**
```bash
cd hospital
flutter run -d chrome
```

Expected browser window opens with the app.

#### 5.2 Run on Android

```bash
# Make sure Android device/emulator is connected
flutter devices

# Run app
flutter run -d android

# Or specify device ID if multiple devices
flutter run -d emulator-5554
```

#### 5.3 Run on iOS

```bash
# Make sure iOS device/simulator is connected
flutter devices

# Run app
flutter run -d ios
```

---

## ✅ Testing the Complete System

### Test 1: Authentication

1. Launch the app
2. Click "Don't have an account? Sign Up"
3. Enter email: `test@example.com`
4. Enter password: `Test@123456`
5. Click "Sign Up"
6. Should authenticate successfully

### Test 2: Clinical Data Entry

1. After login, click "Clinical Data" tab
2. Fill in sample data:
   ```
   Age: 35
   Gender: Male
   Temperature: 37.2
   Systolic BP: 120
   Diastolic BP: 80
   Heart Rate: 72
   Glucose: 95
   Hemoglobin: 13.5
   WBC: 7.2
   Platelets: 250
   ```
3. Click "Get Preliminary Diagnosis"
4. Should see result: "Normal" (with confidence score)

### Test 3: Medical Documents

1. Click "Documents" tab
2. Click "Upload Document"
3. Select a PDF or image file
4. Document should appear in list

### Test 4: Medical History

1. Click "History" tab
2. Should see the diagnosis result from Test 2
3. Click to expand and see details

---

## 🚀 Production Deployment

### Deploy Backend to Cloud

**Option A: Heroku (Free tier available)**

```bash
# Install Heroku CLI
# https://devcenter.heroku.com/articles/heroku-cli

# Login
heroku login

# Create app
heroku create smart-hospital-ml

# Create Procfile
echo "web: gunicorn app:app" > Procfile

# Add runtime.txt
echo "python-3.9.16" > runtime.txt

# Deploy
git push heroku main

# View logs
heroku logs --tail
```

**Option B: Docker + Any Cloud Provider**

```bash
# Create Dockerfile in backend_ml/
FROM python:3.9
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . .
EXPOSE 5000
CMD ["python", "app.py"]

# Build image
docker build -t smart-hospital-ml .

# Run locally
docker run -p 5000:5000 smart-hospital-ml

# Push to Docker Hub
docker tag smart-hospital-ml username/smart-hospital-ml
docker push username/smart-hospital-ml
```

### Deploy Flutter Web to Hosting

**Firebase Hosting**

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Initialize Firebase in project
firebase init hosting

# Build for web
flutter build web

# Deploy
firebase deploy --only hosting
```

---

## 🔐 Environment Variables

### Backend (.env)

Edit `backend_ml/.env`:

```env
FLASK_ENV=production
FLASK_PORT=5000
DEBUG=False
```

For production deployment, also add:

```env
SECRET_KEY=your-secret-key-here
DATABASE_URL=your-database-url
ML_MODEL_PATH=./models/knn_model.pkl
```

---

## 📋 Configuration Checklist

Before going live:

- [ ] Firebase project created and services enabled
- [ ] Firebase credentials in `firebase_options.dart`
- [ ] Backend environment variables configured
- [ ] ML model trained and saved
- [ ] Backend API tested and working
- [ ] Flutter dependencies updated
- [ ] App builds without errors
- [ ] Authentication working
- [ ] Clinical data form submits successfully
- [ ] Predictions display correctly
- [ ] Documents upload and display
- [ ] Medical history shows records
- [ ] All error handling works
- [ ] Security rules configured in Firestore
- [ ] Storage rules configured for documents

---

## 🆘 Troubleshooting

### "pip: command not found"

**Solution:**
```bash
# Use python -m pip instead
python -m pip install -r requirements.txt
```

### "flutter: command not found"

**Solution:**
1. Install Flutter SDK from https://flutter.dev/docs/get-started/install
2. Add Flutter to PATH
3. Restart terminal

### "Firebase initialization failed"

**Solution:**
- Verify `firebase_options.dart` has correct credentials
- Check Firebase project is active in Console
- Delete and regenerate Firebase config if needed

### "ML Backend unavailable" (in app)

**Solution:**
- Ensure Flask backend is running: `python app.py`
- Check backend URL in `ml_api_service.dart`
- Verify no firewall blocking port 5000
- For web deployment, use actual backend URL, not localhost

### Models not found error

**Solution:**
```bash
cd backend_ml
python train_model.py
```

This will recreate the models in the `models/` directory.

---

## 📈 Performance Tips

1. **Backend Optimization**
   - Use production WSGI server (Gunicorn) instead of Flask dev server
   - Add caching for predictions
   - Implement rate limiting

2. **Flutter Optimization**
   - Use release mode: `flutter run --release`
   - Enable aggressive tree-shaking
   - Implement image caching for documents

3. **Database Optimization**
   - Create Firestore indexes for queries
   - Archive old medical records
   - Implement data pagination

---

## 📚 Additional Resources

- [Flutter Getting Started](https://flutter.dev/docs/get-started)
- [Firebase Setup](https://firebase.google.com/docs/flutter/setup)
- [Flask Documentation](https://flask.palletsprojects.com/)
- [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/start)

---

## ✨ You're All Set!

Once you've completed all steps, your Smart Hospital System should be fully operational. 

**Remember:** Always ensure both the backend and Firebase are running/configured properly for the app to function correctly.

For any issues, refer to the troubleshooting section or check the main README.md.
