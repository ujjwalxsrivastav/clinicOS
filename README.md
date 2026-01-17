# clinicOS - Hospital Management System

A comprehensive hospital management system with patient and doctor dashboards.

## 🚀 Setup Instructions

### Prerequisites
- Node.js (for doctor dashboard)
- Flutter (for patient mobile app)
- Firebase account

### Firebase Setup

#### 1. Doctor Dashboard Setup

1. Navigate to the `doctor_dashboard` directory
2. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```
3. Fill in your Firebase credentials in the `.env` file
4. Copy `firebase-config.example.js` to `firebase-config.js`:
   ```bash
   cp firebase-config.example.js firebase-config.js
   ```
5. Update `firebase-config.js` with your actual Firebase configuration

#### 2. Patient App Setup

1. Navigate to the `clinic_os_patient` directory
2. Add your `google-services.json` file to `android/app/` directory
3. Add your Firebase Admin SDK JSON file to the root of `clinic_os_patient` directory
4. Run `flutter pub get` to install dependencies

### Important Security Notes

⚠️ **NEVER commit the following files to Git:**
- `.env` files
- `firebase-config.js`
- `google-services.json`
- Firebase Admin SDK JSON files (`*-firebase-adminsdk-*.json`)

These files contain sensitive API keys and should be kept private.

## 📁 Project Structure

```
clinicos/
├── doctor_dashboard/          # Web dashboard for doctors
│   ├── .env.example          # Environment variables template
│   ├── firebase-config.example.js  # Firebase config template
│   └── ...
├── clinic_os_patient/        # Flutter mobile app for patients
│   └── ...
└── README.md
```

## 🔧 Development

### Doctor Dashboard
Open `index.html` in a web browser or use a local server:
```bash
cd doctor_dashboard
python -m http.server 8000
```

### Patient App
```bash
cd clinic_os_patient
flutter run
```

## 📝 License

This project is private and confidential.
