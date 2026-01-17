# Clinic OS Patient - Tools

This directory contains utility scripts for the Clinic OS Patient application.

## Seed Doctors Script

The `seed_doctors.dart` script populates the Firestore `doctors` collection with sample doctor data.

### Prerequisites

1. **Firebase Configuration**: Ensure your Firebase project is set up and configured
2. **Authentication**: You need appropriate permissions to write to Firestore

### Setup Options

#### Option 1: Firebase Admin SDK (Recommended for production)

1. Install Firebase Admin SDK:
   ```bash
   npm install firebase-admin
   ```

2. Download your service account key from Firebase Console:
   - Go to Project Settings > Service Accounts
   - Generate a new private key
   - Save the JSON file

3. Set environment variable:
   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS="path/to/service-account-key.json"
   ```

4. Run the script:
   ```bash
   dart tools/seed_doctors.dart
   ```

#### Option 2: Flutter/Firebase Client SDK (For development)

1. Configure Firebase in your Flutter app:
   ```dart
   await Firebase.initializeApp(
     options: DefaultFirebaseOptions.currentPlatform,
   );
   ```

2. Ensure you have admin/write permissions or use Firestore Security Rules that allow writes

3. Run the script:
   ```bash
   dart tools/seed_doctors.dart
   ```

### What the script does

- Creates 2 doctor documents in the `doctors` collection
- Checks if doctors already exist before creating them
- Adds the following doctors:
  - **Dr Ujjwal** (Surgeon, Dehradun, ₹500)
  - **Dr Walia** (Physician, Delhi, ₹1000)

### Data Structure

Each doctor document contains:
- `id`: Unique identifier
- `name`: Doctor's full name
- `city`: Practice location
- `specialty`: Medical specialization
- `fee`: Consultation fee in rupees
- `workingDays`: Array of working days (mon-fri)
- `startTime`/`endTime`: Practice hours
- `slotDurationMinutes`: Appointment slot duration
- `photoUrl`: Profile image URL (placeholder)
- `rating`: Doctor rating
- `bio`: Professional description
- Timestamps for tracking

### Troubleshooting

**Permission Denied Error**:
- Ensure your Firebase Security Rules allow writes to the `doctors` collection
- For development, you can temporarily set rules to allow all writes:
  ```javascript
  rules_version = '2';
  service cloud.firestore {
    match /databases/{database}/documents {
      match /{document=**} {
        allow read, write: if true;
      }
    }
  }
  ```

**Authentication Error**:
- Make sure your Firebase project is properly configured
- Check that your service account key is valid and has the right permissions
