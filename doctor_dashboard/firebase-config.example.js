// Firebase configuration - Loads from environment variables
// Make sure to create a .env file based on .env.example

// For development: Load environment variables
// Note: In production, use proper environment variable management
const firebaseConfig = {
  apiKey: process.env.FIREBASE_API_KEY || "YOUR_API_KEY",
  authDomain: process.env.FIREBASE_AUTH_DOMAIN || "YOUR_AUTH_DOMAIN",
  projectId: process.env.FIREBASE_PROJECT_ID || "YOUR_PROJECT_ID",
  storageBucket: process.env.FIREBASE_STORAGE_BUCKET || "YOUR_STORAGE_BUCKET",
  messagingSenderId: process.env.FIREBASE_MESSAGING_SENDER_ID || "YOUR_SENDER_ID",
  appId: process.env.FIREBASE_APP_ID || "YOUR_APP_ID",
  measurementId: process.env.FIREBASE_MEASUREMENT_ID || "YOUR_MEASUREMENT_ID"
};

// Initialize Firebase when CDN scripts are loaded
function initializeFirebase() {
  if (typeof firebase !== 'undefined') {
    // Initialize Firebase
    firebase.initializeApp(firebaseConfig);
    
    // Disable offline persistence to avoid offline errors
    window.db = firebase.firestore();
    window.db.settings({
      cacheSizeBytes: firebase.firestore.CACHE_SIZE_UNLIMITED,
    });
    
    // Enable network
    window.db.enableNetwork().catch(console.error);
    
    window.storage = firebase.storage();
    
    // Also make direct access easier
    window.firebase = firebase;
    
    console.log(' Firebase initialized successfully');
    return true;
  }
  return false;
}

// Wait for Firebase CDN to load
document.addEventListener('DOMContentLoaded', function() {
  // Try to initialize immediately
  if (!initializeFirebase()) {
    // Wait for Firebase to load
    const checkFirebase = setInterval(() => {
      if (initializeFirebase()) {
        clearInterval(checkFirebase);
      }
    }, 100);
  }
});
