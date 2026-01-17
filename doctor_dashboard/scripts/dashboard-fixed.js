// COMPLETE WORKING DASHBOARD - FIXED VERSION
console.log('🔥 Dashboard script loading...');

// Global variables
let currentDoctor = null;
let doctorUnsubscribe = null;
let statsUnsubscribe = null;

// Check authentication
function checkAuth() {
    const doctorData = localStorage.getItem('currentDoctor');
    if (!doctorData) {
        console.log('❌ No doctor logged in, redirecting...');
        window.location.href = 'index.html';
        return null;
    }
    currentDoctor = JSON.parse(doctorData);
    console.log('✅ Doctor authenticated:', currentDoctor.id);
    return currentDoctor;
}

// Wait for Firebase
function waitForFirebase() {
    return new Promise((resolve, reject) => {
        const maxWait = 10000; // 10 seconds
        const start = Date.now();
        
        function check() {
            if (window.db && window.firebaseServices) {
                console.log('✅ Firebase ready!');
                resolve();
            } else if (Date.now() - start > maxWait) {
                reject(new Error('Firebase timeout'));
            } else {
                setTimeout(check, 100);
            }
        }
        check();
    });
}

// Load doctor info with real-time updates
async function loadDoctorInfo() {
    console.log('🔍 Loading doctor info...');
    
    const doctor = checkAuth();
    if (!doctor) return;

    try {
        await waitForFirebase();
        
        // Clean up previous listener
        if (doctorUnsubscribe) {
            doctorUnsubscribe();
            doctorUnsubscribe = null;
        }

        const doctorRef = window.db.collection('doctors').doc(doctor.id);
        console.log('📡 Setting up real-time listener for:', doctor.id);

        doctorUnsubscribe = doctorRef.onSnapshot((doc) => {
            console.log('📨 Doctor data update received');
            
            if (doc.exists) {
                const data = doc.data();
                console.log('✅ Doctor data:', data);
                
                // Update UI immediately
                updateDoctorUI(data);
                
                // Update localStorage
                const updatedDoctor = { ...doctor, ...data };
                localStorage.setItem('currentDoctor', JSON.stringify(updatedDoctor));
                currentDoctor = updatedDoctor;
                
            } else {
                console.warn('⚠️ Doctor document not found, using cached data');
                updateDoctorUI(doctor);
            }
        }, (error) => {
            console.error('❌ Doctor listener error:', error);
            // Fallback to cached data
            updateDoctorUI(doctor);
        });

    } catch (error) {
        console.error('❌ Error setting up doctor listener:', error);
        // Fallback to cached data
        updateDoctorUI(doctor);
    }
}

// Update doctor UI elements
function updateDoctorUI(doctorData) {
    console.log('🎨 Updating doctor UI with:', doctorData.name);
    
    try {
        // Navigation
        const navName = document.getElementById('doctorName');
        const navSpecialty = document.getElementById('doctorSpecialty');
        if (navName) navName.textContent = doctorData.name || 'Doctor';
        if (navSpecialty) navSpecialty.textContent = doctorData.specialty || 'Specialist';

        // Hero section
        const heroName = document.getElementById('heroName');
        if (heroName) {
            const firstName = doctorData.name ? doctorData.name.split(' ')[0] : 'Doctor';
            heroName.textContent = firstName;
        }

        // Profile section
        const profileName = document.getElementById('profileName');
        const profileSpecialty = document.getElementById('profileSpecialty');
        const profileEmail = document.getElementById('profileEmail');
        
        if (profileName) profileName.textContent = doctorData.name || 'Doctor';
        if (profileSpecialty) profileSpecialty.textContent = doctorData.specialty || 'Specialist';
        if (profileEmail) profileEmail.textContent = `${doctorData.id || 'doctor'}@clinicos.com`;

        // Profile photo
        if (doctorData.photoUrl) {
            const avatars = document.querySelectorAll('.profile-avatar, .profile-avatar-large');
            avatars.forEach(avatar => {
                avatar.innerHTML = `<img src="${doctorData.photoUrl}" alt="${doctorData.name}" style="width: 100%; height: 100%; border-radius: 50%; object-fit: cover;">`;
            });
        }

        console.log('✅ Doctor UI updated successfully');
        
    } catch (error) {
        console.error('❌ Error updating doctor UI:', error);
    }
}

// Load statistics with real-time updates
async function loadStatistics() {
    console.log('📊 Loading statistics...');
    
    const doctor = checkAuth();
    if (!doctor) return;

    try {
        await waitForFirebase();
        
        // Clean up previous listener
        if (statsUnsubscribe) {
            statsUnsubscribe();
            statsUnsubscribe = null;
        }

        const appointmentsRef = window.db.collection('appointments');
        const query = appointmentsRef.where('doctorId', '==', doctor.id);
        
        console.log('📡 Setting up stats listener for:', doctor.id);

        statsUnsubscribe = query.onSnapshot((snapshot) => {
            console.log('📨 Appointments data update received');
            
            const appointments = [];
            snapshot.forEach((doc) => {
                const data = doc.data();
                appointments.push({
                    id: doc.id,
                    ...data,
                    date: data.date && data.date.toDate ? data.date.toDate() : new Date(data.date)
                });
            });

            console.log('📋 Total appointments:', appointments.length);
            updateStatsUI(appointments);
            
        }, (error) => {
            console.error('❌ Stats listener error:', error);
            // Show zero stats on error
            updateStatsUI([]);
        });

    } catch (error) {
        console.error('❌ Error setting up stats listener:', error);
        updateStatsUI([]);
    }
}

// Update statistics UI
function updateStatsUI(appointments) {
    console.log('📊 Updating stats UI...');
    
    try {
        const today = new Date();
        const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        const todayEnd = new Date(todayStart.getTime() + 24 * 60 * 60 * 1000);

        // Calculate stats
        const todayCount = appointments.filter(apt => {
            const aptDate = apt.date;
            return aptDate >= todayStart && aptDate < todayEnd && 
                   (apt.status === 'confirmed' || apt.status === 'pending');
        }).length;

        const upcomingCount = appointments.filter(apt => {
            return apt.date >= todayStart && (apt.status === 'confirmed' || apt.status === 'pending');
        }).length;

        const uniquePatients = new Set();
        appointments.forEach(apt => {
            if (apt.patientId) uniquePatients.add(apt.patientId);
            if (apt.forOther && apt.otherPatient?.phone) uniquePatients.add(apt.otherPatient.phone);
        });
        const totalPatients = uniquePatients.size;

        console.log('📈 Stats calculated:', { todayCount, upcomingCount, totalPatients });

        // Update UI with animation
        animateCounter('todayAppointments', todayCount);
        animateCounter('upcomingAppointments', upcomingCount);
        animateCounter('totalPatients', totalPatients);

    } catch (error) {
        console.error('❌ Error updating stats UI:', error);
    }
}

// Animate counter
function animateCounter(elementId, targetValue) {
    const element = document.getElementById(elementId);
    if (!element) return;

    const duration = 1500;
    const startTime = performance.now();
    const startValue = parseInt(element.textContent) || 0;

    function update(currentTime) {
        const elapsed = currentTime - startTime;
        const progress = Math.min(elapsed / duration, 1);
        
        const easeOut = 1 - Math.pow(1 - progress, 3);
        const currentValue = Math.floor(startValue + (targetValue - startValue) * easeOut);
        
        element.textContent = currentValue;
        
        if (progress < 1) {
            requestAnimationFrame(update);
        } else {
            element.textContent = targetValue;
        }
    }
    
    requestAnimationFrame(update);
}

// Logout function
function logout() {
    if (confirm('Are you sure you want to logout?')) {
        // Clean up listeners
        if (doctorUnsubscribe) doctorUnsubscribe();
        if (statsUnsubscribe) statsUnsubscribe();
        
        localStorage.removeItem('currentDoctor');
        window.location.href = 'index.html';
    }
}

// Initialize dashboard
function initDashboard() {
    console.log('🚀 Initializing dashboard...');
    
    // Check if user is logged in
    if (!checkAuth()) return;
    
    // Load data
    loadDoctorInfo();
    loadStatistics();
    
    console.log('✅ Dashboard initialized');
}

// Start dashboard when DOM is ready
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initDashboard);
} else {
    initDashboard();
}

// Cleanup on page unload
window.addEventListener('beforeunload', () => {
    if (doctorUnsubscribe) doctorUnsubscribe();
    if (statsUnsubscribe) statsUnsubscribe();
});

console.log('✅ Dashboard script loaded successfully');
