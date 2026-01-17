# ClinicOS Doctor Dashboard

A premium web-based doctor dashboard that integrates with Firebase to manage appointments, patient data, and prescriptions.

## 🚀 Features

### ✅ **Authentication System**
- Secure login for doctors
- Session management with localStorage
- Auto-redirect protection

### ✅ **Real-time Firebase Integration**
- Fetches actual appointment data from Firebase
- Loads real doctor information from Firestore
- Syncs with Flutter app database

### ✅ **Profile Management**
- Edit doctor profile with real-time updates
- Profile photo upload to Firebase Storage
- Working days and schedule management
- Sync between web dashboard and mobile app

### ✅ **Appointment Management**
- View all appointments with real patient data
- Filter by status (All, Today, Upcoming, Completed, Cancelled)
- Search by patient name, phone, or appointment ID
- Complete/Cancel appointments with Firebase sync
- Card and list view modes

### ✅ **Prescription System**
- Write prescriptions for each patient
- Add multiple medications with dosage and instructions
- Preview and print prescriptions
- Save prescriptions to Firebase
- Professional prescription format

### ✅ **Premium UI/UX**
- Glassmorphism design effects
- Smooth animations and transitions
- Responsive design for all devices
- Modern gradient backgrounds
- Interactive hover effects

## 🔧 Setup Instructions

### 1. **Firebase Configuration**
Update `firebase-config.js` with your actual Firebase config:

```javascript
const firebaseConfig = {
  apiKey: "your-api-key",
  authDomain: "your-project.firebaseapp.com",
  projectId: "your-project-id",
  storageBucket: "your-project.appspot.com",
  messagingSenderId: "your-sender-id",
  appId: "your-app-id"
};
```

### 2. **Firestore Database Structure**

#### **Doctors Collection** (`doctors/{doctorId}`)
```javascript
{
  name: "Dr. Ujjwal",
  specialty: "Cardiologist", 
  city: "Delhi",
  fee: 500,
  workingDays: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"],
  startTime: "09:00",
  endTime: "18:00",
  slotDurationMinutes: 30,
  photoUrl: "https://...",
  rating: 4.8,
  bio: "Experienced cardiologist...",
  createdAt: timestamp,
  updatedAt: timestamp
}
```

#### **Appointments Collection** (`appointments/{appointmentId}`)
```javascript
{
  doctorId: "ujjwal",
  patientId: "patient123",
  date: timestamp,
  startTime: "10:00",
  endTime: "10:30", 
  fee: 500,
  status: "confirmed", // pending, confirmed, cancelled, completed
  paid: false,
  forOther: false,
  otherPatient: {
    name: "John Doe",
    phone: "+91 98765 43210",
    email: "john@example.com"
  },
  createdAt: timestamp,
  updatedAt: timestamp
}
```

#### **Users Collection** (`users/{userId}`)
```javascript
{
  name: "Patient Name",
  phone: "+91 98765 43210",
  email: "patient@example.com",
  // other patient fields...
}
```

#### **Prescriptions Collection** (`prescriptions/{prescriptionId}`)
```javascript
{
  appointmentId: "appointment123",
  doctorId: "ujjwal",
  patientId: "patient123",
  diagnosis: "Common cold",
  symptoms: "Fever, cough, headache",
  medications: [
    {
      name: "Paracetamol",
      dosage: "500mg", 
      frequency: "Twice daily",
      duration: "5 days",
      instructions: "Take after meals"
    }
  ],
  instructions: "Rest and drink plenty of fluids",
  followUpDate: timestamp,
  doctorNotes: "Private notes",
  createdAt: timestamp,
  updatedAt: timestamp
}
```

### 3. **Firebase Storage Rules**
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /doctors/{doctorId}/{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 4. **Firestore Security Rules**
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /doctors/{doctorId} {
      allow read, write: if true; // Adjust based on your auth
    }
    
    match /appointments/{appointmentId} {
      allow read, write: if true; // Adjust based on your auth
    }
    
    match /prescriptions/{prescriptionId} {
      allow read, write: if true; // Adjust based on your auth
    }
    
    match /users/{userId} {
      allow read: if true; // Allow reading patient data
    }
  }
}
```

## 🔐 **Login Credentials**

- **Dr. Ujjwal**: `ujjwal` / `admin123`
- **Dr. Walia**: `walia` / `admin123`

## 🌐 **Usage**

1. Open `index.html` in a web browser
2. Login with doctor credentials
3. Navigate between Dashboard and Appointments
4. Edit profile, manage appointments, write prescriptions

## 📱 **Mobile App Sync**

The dashboard automatically syncs with your Flutter mobile app:
- Profile updates reflect in both web and mobile
- Appointment changes sync in real-time
- Prescriptions are accessible from mobile app

## 🎨 **UI Features**

- **Glassmorphism effects** with backdrop blur
- **Smooth animations** and micro-interactions
- **Responsive design** for desktop, tablet, mobile
- **Professional color scheme** with gradients
- **Interactive elements** with hover effects
- **Loading states** and error handling
- **Toast notifications** for user feedback

## 🔧 **Technical Stack**

- **Frontend**: HTML5, CSS3, Vanilla JavaScript
- **Backend**: Firebase Firestore, Firebase Storage
- **Authentication**: Custom login system
- **Styling**: Modern CSS with glassmorphism
- **Icons**: Font Awesome 6
- **Fonts**: Google Fonts (Poppins)

## 📋 **Browser Support**

- Chrome 80+
- Firefox 75+
- Safari 13+
- Edge 80+

## 🚀 **Deployment**

Simply host the files on any web server:
- GitHub Pages
- Netlify
- Vercel
- Firebase Hosting
- Any static hosting service

No build process required - it's pure HTML/CSS/JS!
