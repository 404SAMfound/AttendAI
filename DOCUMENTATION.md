# Attendance AI — Project Documentation

## 1. Project Overview

Attendance AI is a Flutter-based mobile application with a Python FastAPI backend for face-recognition-based attendance tracking. The app supports two user roles:

- **Student** — Register face during signup, mark attendance via face scan
- **Professor** — Manage classes, subjects, and view attendance records

---

## 2. Architecture

```
┌─────────────────────────────────────────────────────┐
│                  Flutter App (Dart)                  │
│  ┌────────────┐  ┌──────────────┐  ┌─────────────┐  │
│  │ Firebase   │  │ Cloud        │  │ FastAPI     │  │
│  │ Auth       │  │ Firestore    │  │ (Python)    │  │
│  │ (anon,     │  │ (student/    │  │ /register-  │  │
│  │  email,    │  │  professor   │  │ face        │  │
│  │  google)   │  │  data)       │  │ /recognize- │  │
│  └─────┬──────┘  └──────┬───────┘  │ face        │  │
│        │                │          └──────┬───────┘  │
└────────┼────────────────┼─────────────────┼──────────┘
         │                │                 │
         ▼                ▼                 ▼
   Firebase Auth    Cloud Firestore    Firebase Storage
                                       (face images)
```

| Layer | Technology | Purpose |
|-------|-----------|---------|
| Frontend | Flutter / Dart | Mobile UI, camera, form handling |
| Authentication | Firebase Auth | Anonymous (student), Email/Password & Google (professor) |
| Database | Cloud Firestore | Student & professor profiles, attendance records |
| File Storage | Firebase Storage | Captured face images |
| Face Processing | Python FastAPI | Face detection, 128-d embedding extraction, recognition |
| Face Library | face_recognition (dlib) | Face encoding and comparison |

---

## 3. Screens Built (UI)

### 3.1 Auth Screen (`lib/auth/auth_screen.dart`)
- **Glassmorphism UI** with gradient background
- **Student / Professor toggle** at the top
- **Student Signup Form**: First Name, Last Name, Roll No, Phone, Branch, Year, Semester, Gender → "Next" button
- **Professor Signup (Step 1)**: Google sign-in button OR Email + Password → Sign Up
- **Professor Signup (Step 2)**: Name, Age, Phone, Years, Semesters, Branches (multi-select), Subjects (search & add chips) → "Complete Sign Up"
- **Login Mode (Professor)**: Google sign-in OR Email + Password → Login
- **Login Mode (Student)**: Face scan placeholder (coming soon)

### 3.2 Face Registration Screen (`lib/auth/face_registration_screen.dart`)
- Front camera preview
- "Capture Face" button → takes photo
- "Upload & Continue" → saves to Firebase Storage at `faces/{studentUid}/face.jpg`
- "Retake Photo" option
- Navigates to `StudentDashboard` on success

### 3.3 Professor Details Screen (`lib/auth/prof_details_screen.dart`)
- Post-login form for professors who signed in (not new signup)
- Name, Age, Phone, Subjects, Years, Semesters, Branches
- Saves to Firestore `professors/{uid}`

### 3.4 Student Dashboard (`lib/dashboard/student_dashboard.dart`)
- Placeholder UI with gradient background
- Logout icon (top-right corner)
- Coming soon: attendance history, face login

### 3.5 Professor Dashboard (`lib/dashboard/professor_dashboard.dart`)
- Placeholder UI with gradient background
- Logout icon (top-right corner)
- Coming soon: class management, attendance view

### 3.6 Placeholder Files (empty)
- `lib/auth/student_login_screen.dart`
- `lib/auth/student_signup_screen.dart`
- `lib/auth/prof_login_screen.dart`
- `lib/auth/prof_signup_screen.dart`
- `lib/widgets/custom_button.dart`
- `lib/widgets/custom_textfield.dart`

---

## 4. Firebase Setup

### Project Details
- **Project ID**: `attendai-955da`
- **Storage Bucket**: `attendai-955da.appspot.com`

### Authentication (Firebase Auth)
| Provider | Status | Used By |
|----------|--------|---------|
| Anonymous | ✅ Enabled | Student signup |
| Email/Password | ✅ Enabled | Professor signup & login |
| Google | ✅ Enabled | Professor signup & login |

### Firestore Collections

#### `students/{uid}`
| Field | Type | Description |
|-------|------|-------------|
| `firstName` | String | Student's first name |
| `lastName` | String | Student's last name |
| `rollNo` | String | Roll number |
| `branch` | String | Branch (e.g. "CSE", "ECE") |
| `year` | Number | Year (1-4) |
| `semester` | Number | Semester (1-8) |
| `phone` | String | Phone number |
| `gender` | String | Male / Female / Other |
| `deviceId` | String | Unique device identifier |
| `faceEmbedding` | Array (128 floats) | Face recognition embedding *(populated by Python backend)* |
| `faceImageUrl` | String | Public URL of face image in Storage |

#### `professors/{uid}`
| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Professor's name |
| `age` | Number | Age |
| `phone` | String | Phone number |
| `email` | String | Email address |
| `years` | Array of Numbers | Years they teach |
| `semesters` | Array of Numbers | Semesters they teach |
| `branches` | Array of Strings | Branches they teach |
| `subjects` | Array of Strings | Subjects they teach |

### Firebase Storage
- Path: `faces/{studentUid}/face.jpg`
- Stores captured face image for face recognition

### Security Rules (Test Mode)
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

---

## 5. Data Models

### StudentModel (`lib/models/student_model.dart`)
```dart
StudentModel({
  String? uid,
  required String firstName,
  required String lastName,
  required String rollNo,
  required String branch,
  required int year,
  required int semester,
  required String phone,
  required String gender,
  String? deviceId,
})
```

### ProfModel (`lib/models/prof_model.dart`)
```dart
ProfModel({
  String? uid,
  required String name,
  required int age,
  required String phone,
  required List<int> years,
  required List<int> semesters,
  required List<String> branches,
  required List<String> subjects,
  required String email,
})
```

---

## 6. Services Layer

### `lib/services/auth_service.dart`
| Method | Returns | Description |
|--------|---------|-------------|
| `signUpWithEmail(email, password)` | `Future<UserCredential>` | Create account with email/password |
| `signInWithEmail(email, password)` | `Future<UserCredential>` | Sign in with email/password |
| `signInWithGoogle()` | `Future<UserCredential?>` | Google sign-in (always shows account picker) |
| `signInAnonymously()` | `Future<UserCredential>` | Anonymous sign-in for students |
| `getCurrentUserId()` | `String?` | Returns current Firebase UID |
| `signOut()` | `Future<void>` | Signs out from Firebase |

### `lib/services/firestore_service.dart`
| Method | Returns | Description |
|--------|---------|-------------|
| `setData(collection, docId, data)` | `Future<void>` | Create/update a document |
| `getData(collection, docId)` | `Future<Map?> | Read a document |

### `lib/services/student_signup_service.dart`
- `signupStudent(StudentModel)` → writes to Firestore `students/{uid}`
- Generates device ID via `DeviceService`

### `lib/services/prof_signup_service.dart`
- `signupProfessor(ProfModel)` → writes to Firestore `professors/{uid}`

### `lib/services/device_service.dart`
- `getDeviceId()` → returns unique identifier (Firebase Installation ID or random fallback)

---

## 7. Known Issues & Fixes

### ✅ Fixed: Loading spinner hangs forever
**Root cause:** Firebase operations (anonymous auth, Firestore writes) were hanging without returning or throwing, so `_isLoading` was never reset to `false`.

**Fix:** Added `.timeout(Duration(seconds: 30))` to all Firebase operations in:
- `_handleStudentNext()` — `signInAnonymously()` + `signupStudent()`
- `_handleProfEmailSignUp()` — `signUpWithEmail()`
- `_handleProfSubmit()` — `signupProfessor()`
- `_handleProfEmailLogin()` — `signInWithEmail()`

Added `on TimeoutException` catch blocks showing a user-friendly error message.

### ✅ Fixed: App doesn't persist login session
**Root cause:** `main.dart` always showed `AuthScreen` regardless of whether the user was already authenticated.

**Fix:** Removed `StreamBuilder` from `main.dart` (it was also causing navigation issues during signup). Added `_checkExistingAuth()` in `AuthScreen.initState()` that does a one-time check of `FirebaseAuth.instance.currentUser` and redirects appropriately.

### ✅ Fixed: Google account picker not showing
**Root cause:** Google Sign-In SDK cached the last used account.

**Fix:** Added `await GoogleSignIn().signOut()` before `GoogleSignIn().signIn()` in `AuthService.signInWithGoogle()`.

### ✅ Fixed: Student signup navigates to wrong screen
**Root cause:** `StreamBuilder` in `main.dart` was subscribed to `authStateChanges()`. When anonymous sign-in completed during student signup, it replaced the widget tree with `StudentDashboard`, overriding the navigation to `FaceRegistrationScreen`.

**Fix:** Removed `StreamBuilder` from `main.dart`, using one-time auth check in `AuthScreen.initState()` instead.

---

## 8. Python Backend

### Location: `backend/` folder

### Files

| File | Purpose |
|------|---------|
| `requirements.txt` | Python dependencies |
| `main.py` | FastAPI server with `/register-face` and `/recognize-face` endpoints |
| `face_utils.py` | Face embedding extraction and comparison utilities |
| `service_account.json` | 🔑 Firebase Admin SDK key (downloaded from Firebase Console) |

### Endpoints

#### `POST /register-face`
- **Input:** `studentUid` (form field) + `file` (face image multipart upload)
- **Process:**
  1. Extract 128-d face embedding using `face_recognition`
  2. Upload face image to Firebase Storage at `faces/{studentUid}/face.jpg`
  3. Save embedding + image URL to Firestore `students/{studentUid}` document
- **Output:** `{"success": true, "imageUrl": "..."}`
- **Error:** `400` if no face detected

#### `POST /recognize-face`
- **Input:** `file` (face image multipart upload)
- **Process:**
  1. Extract 128-d embedding from input image
  2. Fetch all student documents from Firestore that have `faceEmbedding`
  3. Compare input embedding against each stored embedding (cosine similarity)
  4. Return best match if similarity > threshold (0.5)
- **Output:** `{"match": {"uid": "...", "name": "...", "rollNo": "...", "confidence": 0.92}}` or `{"match": null}`

### Firebase Admin SDK Initialization
```python
import firebase_admin
from firebase_admin import credentials, firestore, storage

cred = credentials.Certificate("service_account.json")
firebase_admin.initialize_app(cred, {
    "storageBucket": "attendai-955da.appspot.com",
})
db = firestore.client()
bucket = storage.bucket()
```

### How to Run
```bash
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
python main.py
# Server starts at http://0.0.0.0:8000
# Swagger docs at http://localhost:8000/docs
```

---

## 9. Future Roadmap

### Phase 1 — Core Attendance (Next)
- [ ] **Attendance screen** in Flutter — opens camera, snaps face, calls `/recognize-face`
- [ ] **Show match result** — student name + confidence
- [ ] **Mark attendance** in Firestore: `attendance/{uid}/{date}` document
- [ ] **Professor attendance view** — see who's present in their class

### Phase 2 — Enhanced Features
- [ ] **Face login for students** — scan face to sign in (no form)
- [ ] **Real-time attendance tracking** with Firestore listeners
- [ ] **Attendance reports** — export as CSV/PDF
- [ ] **Push notifications** for absent students

### Phase 3 — Production Ready
- [ ] Lock down Firestore security rules
- [ ] Environment-based config (dev/staging/prod)
- [ ] Error monitoring (Sentry / Crashlytics)
- [ ] Deploy Python backend to cloud (Render / Railway / Cloud Run)
- [ ] Multi-device support
- [ ] Offline support with local storage

---

## 10. Setup Instructions

### Flutter App (Android Studio)
```bash
cd attendance_w_ai
flutter pub get
flutter run
```

### Python Backend (VS Code)
```bash
cd attendance_w_ai/backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
python main.py
```

### Firebase Prerequisites
- Firebase project `attendai-955da` created
- Anonymous, Email/Password, and Google sign-in enabled in Authentication
- Firestore database created (test mode)
- Firebase Storage enabled
- `google-services.json` placed in `android/app/`
- `service_account.json` placed in `backend/`

---

## 11. Tech Stack Summary

| Component | Technology | Version |
|-----------|-----------|---------|
| Mobile App | Flutter (Dart) | 3.x |
| Backend | Python (FastAPI) | 3.14 |
| Face Library | face_recognition (dlib) | 1.3.0 |
| Auth | Firebase Auth | ^6.5.2 |
| Database | Cloud Firestore | ^6.5.0 |
| Storage | Firebase Storage | ^13.4.2 |
| Google Sign-In | google_sign_in | ^6.2.1 |
| Camera | camera | ^0.11.1 |
| HTTP | http package | (planned) |
