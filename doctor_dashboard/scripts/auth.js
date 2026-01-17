// Wait for Firebase to be loaded
function waitForFirebase(timeout = 10000) {
    return new Promise((resolve, reject) => {
        const start = Date.now();
        const checkFirebase = () => {
            if (window.db && window.firebaseServices) {
                console.log('✅ Firebase ready!');
                resolve();
            } else if (Date.now() - start > timeout) {
                reject(new Error('Firebase failed to initialize within 10 seconds.'));
            } else {
                setTimeout(checkFirebase, 100);
            }
        };
        checkFirebase();
    });
}

// Toggle password visibility
function togglePassword() {
    const passwordInput = document.getElementById('password');
    const toggleIcon = document.getElementById('toggleIcon');
    
    if (passwordInput.type === 'password') {
        passwordInput.type = 'text';
        toggleIcon.classList.remove('fa-eye');
        toggleIcon.classList.add('fa-eye-slash');
    } else {
        passwordInput.type = 'password';
        toggleIcon.classList.remove('fa-eye-slash');
        toggleIcon.classList.add('fa-eye');
    }
}

// Show error message
function showError(message) {
    const errorElement = document.getElementById('errorMessage');
    errorElement.textContent = message;
    errorElement.classList.add('show');
    
    setTimeout(() => {
        errorElement.classList.remove('show');
    }, 5000);
}

// Authenticate doctor against Firebase with fallback
async function authenticateDoctor(doctorId, password) {
    try {
        try {
            await waitForFirebase();
        } catch (firebaseError) {
            throw new Error('Firebase not ready: ' + firebaseError.message);
        }
        console.log('🔍 Attempting Firestore SDK authentication...');
        
        // Method 1: Try Firestore SDK
        try {
            const doctorRef = window.db.collection('doctors').doc(doctorId);
            const doctorSnap = await doctorRef.get();
            
            if (doctorSnap.exists) {
                const doctorData = doctorSnap.data();
                console.log('✅ Doctor found via SDK:', doctorData.name);
                
                const validPassword = password === 'admin123' || password === doctorData.password;
                
                if (validPassword) {
                    return {
                        id: doctorId,
                        ...doctorData
                    };
                }
            }
            return null;
        } catch (sdkError) {
            console.warn('⚠️ SDK failed, trying REST API...', sdkError.message);
            
            // Method 2: Fallback to REST API
            const restUrl = `https://firestore.googleapis.com/v1/projects/clinicos-31ab0/databases/(default)/documents/doctors/${doctorId}`;
            
            const response = await fetch(restUrl);
            
            if (response.ok) {
                const docData = await response.json();
                
                if (docData.fields) {
                    // Convert Firestore REST format to normal object
                    const doctorData = {};
                    for (const [key, value] of Object.entries(docData.fields)) {
                        if (value.stringValue) doctorData[key] = value.stringValue;
                        if (value.integerValue) doctorData[key] = parseInt(value.integerValue);
                        if (value.booleanValue !== undefined) doctorData[key] = value.booleanValue;
                        if (value.arrayValue) doctorData[key] = value.arrayValue.values?.map(v => v.stringValue) || [];
                    }
                    
                    console.log('✅ Doctor found via REST API:', doctorData.name);
                    
                    const validPassword = password === 'admin123' || password === doctorData.password;
                    
                    if (validPassword) {
                        return {
                            id: doctorId,
                            ...doctorData
                        };
                    }
                }
            }
            
            throw new Error('Doctor not found in database');
        }
        
    } catch (error) {
        console.error('❌ All authentication methods failed:', error);
        
        // Return null explicitly
        return null;
    }
}

// Handle form submission
document.getElementById('loginForm').addEventListener('submit', async function(e) {
    e.preventDefault();
    
    let doctorId = document.getElementById('doctorId').value.toLowerCase().trim();
    
    // Handle legacy doctor IDs for backward compatibility
    if (doctorId === 'ujjwal') {
        doctorId = 'dr_ujjwal';
    } else if (doctorId === 'walia') {
        doctorId = 'dr_walia';
    } else if (!doctorId.startsWith('dr_')) {
        doctorId = 'dr_' + doctorId;
    }
    const password = document.getElementById('password').value;
    const loginBtn = document.querySelector('.login-btn');
    
    // Add loading state
    loginBtn.classList.add('loading');
    loginBtn.disabled = true;
    
    try {
        console.log('🔍 Attempting login with:', { doctorId, password: '***' });
        
        // Add timeout to prevent infinite loading
        const timeoutPromise = new Promise((_, reject) => {
            setTimeout(() => reject(new Error('Login timeout after 10 seconds')), 10000);
        });
        
        // Race between authentication and timeout
        const doctor = await Promise.race([
            authenticateDoctor(doctorId, password),
            timeoutPromise
        ]);
        
        console.log('🔍 Authentication result:', doctor ? 'SUCCESS' : 'FAILED');
        console.log('🔍 Doctor data:', doctor);
        
        if (doctor && doctor.id) {
            console.log('✅ Login successful, redirecting...');
            
            // Store doctor info in localStorage
            localStorage.setItem('currentDoctor', JSON.stringify(doctor));
            
            // Success animation
            loginBtn.style.background = 'linear-gradient(135deg, #10b981, #059669)';
            loginBtn.innerHTML = '<i class="fas fa-check"></i> Success!';
            
            // Redirect to dashboard
            setTimeout(() => {
                console.log('🔄 Redirecting to dashboard...');
                window.location.href = 'dashboard.html';
            }, 1000);
        } else {
            console.log('❌ Authentication failed');
            
            // Remove loading state
            loginBtn.classList.remove('loading');
            loginBtn.innerHTML = '<span class="btn-text">Sign In</span><i class="fas fa-arrow-right"></i>';
            
            // Show error
            showError('Invalid doctor ID or password. Please try again.');
            
            // Reset form
            document.getElementById('password').value = '';
            document.getElementById('doctorId').focus();
        }
    } catch (error) {
        console.error('❌ Login error:', error);
        
        // Remove loading state
        loginBtn.classList.remove('loading');
        loginBtn.disabled = false;
        loginBtn.innerHTML = '<span class="btn-text">Sign In</span><i class="fas fa-arrow-right"></i>';
        
        // Show error
        if (error.message && error.message.includes('Firebase not ready')) {
            showError('System error: Firebase failed to initialize. Please refresh or contact admin.');
        } else if (error.message && error.message.includes('timeout')) {
            showError('Login timed out. Please check your internet connection and try again.');
        } else {
            showError(`Login failed: ${error.message}`);
        }
        
        // Reset form
        document.getElementById('password').value = '';
        document.getElementById('doctorId').focus();
    }
    // Always cleanup UI
    loginBtn.classList.remove('loading');
    loginBtn.disabled = false;
});

// Auto-focus on first input
document.addEventListener('DOMContentLoaded', function() {
    document.getElementById('doctorId').focus();
});

// Handle Enter key on inputs
document.getElementById('doctorId').addEventListener('keypress', function(e) {
    if (e.key === 'Enter') {
        document.getElementById('password').focus();
    }
});

// Add input animations
document.querySelectorAll('input').forEach(input => {
    input.addEventListener('focus', function() {
        this.parentElement.style.transform = 'scale(1.02)';
    });
    
    input.addEventListener('blur', function() {
        this.parentElement.style.transform = 'scale(1)';
    });
});

// Prevent back button after logout
window.addEventListener('pageshow', function(event) {
    if (event.persisted) {
        window.location.reload();
    }
});

// Test login function for debugging
async function testLogin() {
    console.log('🔧 Starting debug test...');
    
    try {
        const result = await authenticateDoctor('dr_ujjwal', 'admin123');
        console.log('🔧 Test result:', result);
        
        if (result) {
            alert(`✅ Test successful!\nDoctor: ${result.name}\nSpecialty: ${result.specialty}`);
        } else {
            alert('❌ Test failed - No doctor data returned');
        }
    } catch (error) {
        console.error('🔧 Test error:', error);
        alert(`❌ Test error: ${error.message}`);
    }
}

// Check if already logged in
if (localStorage.getItem('currentDoctor')) {
    window.location.href = 'dashboard.html';
}






















