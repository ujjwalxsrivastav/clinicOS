// Check authentication
function checkAuth() {
    const currentDoctor = localStorage.getItem('currentDoctor');
    if (!currentDoctor) {
        window.location.href = 'index.html';
        return null;
    }
    return JSON.parse(currentDoctor);
}

// Wait for Firebase to be loaded
function waitForFirebase() {
    return new Promise((resolve) => {
        const checkFirebase = () => {
            if (window.db && window.firebaseServices) {
                resolve();
            } else {
                setTimeout(checkFirebase, 100);
            }
        };
        checkFirebase();
    });
}

// Logout function
function logout() {
    if (confirm('Are you sure you want to logout?')) {
        localStorage.removeItem('currentDoctor');
        window.location.href = 'index.html';
    }
}

// Load doctor information from Firebase (real-time)
function loadDoctorInfo() {
    const doctor = checkAuth();
    if (!doctor) return;

    waitForFirebase().then(() => {
        const { doc, onSnapshot } = window.firebaseServices;
        const doctorRef = doc(window.db, 'doctors', doctor.id);
        console.log('[doctorInfo] Setting up listener for:', doctor.id, 'path:', doctorRef.path);
        
        // Remove previous listener if any
        if (window.doctorInfoUnsubscribe) window.doctorInfoUnsubscribe();

        window.doctorInfoUnsubscribe = onSnapshot(doctorRef, (doctorSnap) => {
            console.log('[doctorInfo] onSnapshot fired:', doctorRef.path, 'exists:', doctorSnap.exists());
            if (doctorSnap.exists()) {
                const doctorData = doctorSnap.data();
                console.log('[doctorInfo] Data:', doctorData);
                // Update navigation
                document.getElementById('doctorName').textContent = doctorData.name || doctor.name;
                document.getElementById('doctorSpecialty').textContent = doctorData.specialty || doctor.specialty;
                // Update hero section
                const firstName = (doctorData.name || doctor.name).split(' ')[1] || (doctorData.name || doctor.name).split(' ')[0];
                console.log('[doctorInfo] First name:', firstName);
                document.getElementById('heroName').textContent = firstName;
                // Update profile section
                document.getElementById('profileName').textContent = doctorData.name || doctor.name;
                document.getElementById('profileSpecialty').textContent = doctorData.specialty || doctor.specialty;
                document.getElementById('profileEmail').textContent = `${doctor.id}@clinicos.com`;
                // Store updated doctor data
                const updatedDoctor = { ...doctor, ...doctorData };
                localStorage.setItem('currentDoctor', JSON.stringify(updatedDoctor));
            } else {
                console.warn('[doctorInfo] No such document, fallback to local data:', doctor.id);
                // Fallback to stored data
                document.getElementById('doctorName').textContent = doctor.name;
                document.getElementById('doctorSpecialty').textContent = doctor.specialty;
                document.getElementById('heroName').textContent = doctor.name.split(' ')[1] || doctor.name.split(' ')[0];
                document.getElementById('profileName').textContent = doctor.name;
                document.getElementById('profileSpecialty').textContent = doctor.specialty;
                document.getElementById('profileEmail').textContent = `${doctor.id}@clinicos.com`;
            }
        }, (error) => {
            console.error('[doctorInfo] Error loading doctor info (realtime):', error);
        });
    }).catch(error => {
        console.error('Error loading doctor info:', error);
    });
}

// Load real appointment statistics from Firebase with real-time updates
async function loadStatistics() {
    const doctor = checkAuth();
    if (!doctor) return;
    
    try {
        await waitForFirebase();
        
        const { collection, query, where, onSnapshot } = window.firebaseServices;
        const appointmentsRef = collection(window.db, 'appointments');
        const doctorAppointmentsQuery = query(appointmentsRef, where('doctorId', '==', doctor.id));
        
        // Set up real-time listener for statistics
        const unsubscribe = onSnapshot(doctorAppointmentsQuery, (querySnapshot) => {
            const appointments = [];
            
            querySnapshot.forEach((doc) => {
                const data = doc.data();
                appointments.push({
                    id: doc.id,
                    ...data,
                    date: data.date.toDate ? data.date.toDate() : new Date(data.date)
                });
            });
            
            // Calculate statistics
            const today = new Date();
            const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
            const todayEnd = new Date(todayStart.getTime() + 24 * 60 * 60 * 1000);
            
            const todayCount = appointments.filter(apt => {
                const aptDate = apt.date;
                return aptDate >= todayStart && aptDate < todayEnd && 
                       (apt.status === 'confirmed' || apt.status === 'pending');
            }).length;
            
            const upcomingCount = appointments.filter(apt => {
                return apt.date >= todayStart && (apt.status === 'confirmed' || apt.status === 'pending');
            }).length;
            
          // Get unique patients count
            const uniquePatients = new Set();
            appointments.forEach(apt => {
                if (apt.patientId) uniquePatients.add(apt.patientId);
                if (apt.forOther && apt.otherPatient?.phone) uniquePatients.add(apt.otherPatient.phone);
            });
            const totalPatients = uniquePatients.size;
            
            // Animate counters
            setTimeout(() => {
                animateCounter('todayAppointments', todayCount);
                animateCounter('upcomingAppointments', upcomingCount);
                animateCounter('totalPatients', totalPatients);
            }, 500);
            
            console.log(`📊 Statistics updated: Today: ${todayCount}, Upcoming: ${upcomingCount}, Total Patients: ${totalPatients}`);
        }, (error) => {
            console.error('Error in real-time statistics listener:', error);
            // Fallback to dummy data
            setTimeout(() => {
                animateCounter('todayAppointments', 0);
                animateCounter('upcomingAppointments', 0);
                animateCounter('totalPatients', 0);
            }, 1000);
        });
        
        // Store unsubscribe function for cleanup
        window.statisticsUnsubscribe = unsubscribe;
        
    } catch (error) {
        console.error('Error setting up statistics listener:', error);
        // Fallback to dummy data
        setTimeout(() => {
            animateCounter('todayAppointments', 0);
            animateCounter('upcomingAppointments', 0);
            animateCounter('totalPatients', 0);
        }, 1000);
    }
}

// Animate counter function
function animateCounter(elementId, targetValue) {
    const element = document.getElementById(elementId);
    const duration = 2000; // 2 seconds
    const startTime = performance.now();
    
    function updateCounter(currentTime) {
        const elapsed = currentTime - startTime;
        const progress = Math.min(elapsed / duration, 1);
        
        // Easing function for smooth animation
        const easeOutQuart = 1 - Math.pow(1 - progress, 4);
        const currentValue = Math.floor(easeOutQuart * targetValue);
        
        element.textContent = currentValue;
        
        if (progress < 1) {
            requestAnimationFrame(updateCounter);
        } else {
            element.textContent = targetValue;
        }
    }
    
    requestAnimationFrame(updateCounter);
}

// Add hover effects to cards
function addCardEffects() {
    const cards = document.querySelectorAll('.stat-card, .action-card');
    
    cards.forEach(card => {
        card.addEventListener('mouseenter', function() {
            this.style.transform = 'translateY(-8px) scale(1.02)';
        });
        
        card.addEventListener('mouseleave', function() {
            this.style.transform = 'translateY(0) scale(1)';
        });
    });
}

// Add ripple effect to buttons
function addRippleEffect() {
    const buttons = document.querySelectorAll('.action-btn, .edit-btn, .fab');
    
    buttons.forEach(button => {
        button.addEventListener('click', function(e) {
            const ripple = document.createElement('span');
            const rect = this.getBoundingClientRect();
            const size = Math.max(rect.width, rect.height);
            const x = e.clientX - rect.left - size / 2;
            const y = e.clientY - rect.top - size / 2;
            
            ripple.style.width = ripple.style.height = size + 'px';
            ripple.style.left = x + 'px';
            ripple.style.top = y + 'px';
            ripple.classList.add('ripple');
            
            this.appendChild(ripple);
            
            setTimeout(() => {
                ripple.remove();
            }, 600);
        });
    });
}

// Add floating animation to FAB
function animateFAB() {
    const fab = document.querySelector('.fab');
    let isFloating = true;
    
    function float() {
        if (isFloating) {
            fab.style.transform = 'translateY(-4px) scale(1.05)';
            setTimeout(() => {
                if (isFloating) {
                    fab.style.transform = 'translateY(0) scale(1)';
                }
            }, 1000);
        }
    }
    
    setInterval(float, 2000);
    
    fab.addEventListener('mouseenter', () => {
        isFloating = false;
        fab.style.transform = 'scale(1.1)';
    });
    
    fab.addEventListener('mouseleave', () => {
        isFloating = true;
        fab.style.transform = 'scale(1)';
    });
}

// Add parallax effect to hero section
function addParallaxEffect() {
    window.addEventListener('scroll', () => {
        const scrolled = window.pageYOffset;
        const heroContent = document.querySelector('.hero-content');
        
        if (heroContent) {
            const speed = scrolled * 0.5;
            heroContent.style.transform = `translateY(${speed}px)`;
        }
    });
}

// Add typing effect to hero title
function addTypingEffect() {
    const heroTitle = document.querySelector('.hero-title');
    const doctor = JSON.parse(localStorage.getItem('currentDoctor'));
    
    if (heroTitle && doctor) {
        const text = `Welcome back, ${doctor.name.split(' ')[1]}! 👋`;
        heroTitle.innerHTML = '';
        
        let i = 0;
        function typeWriter() {
            if (i < text.length) {
                heroTitle.innerHTML += text.charAt(i);
                i++;
                setTimeout(typeWriter, 100);
            }
        }
        
        setTimeout(typeWriter, 500);
    }
}

// Add smooth scroll for navigation
function addSmoothScroll() {
    document.querySelectorAll('a[href^="#"]').forEach(anchor => {
        anchor.addEventListener('click', function (e) {
            e.preventDefault();
            const target = document.querySelector(this.getAttribute('href'));
            if (target) {
                target.scrollIntoView({
                    behavior: 'smooth',
                    block: 'start'
                });
            }
        });
    });
}

// Add loading skeleton effect
function showLoadingSkeleton() {
    const skeletonElements = document.querySelectorAll('.skeleton');
    skeletonElements.forEach(element => {
        element.classList.add('loading');
    });
    
    setTimeout(() => {
        skeletonElements.forEach(element => {
            element.classList.remove('loading', 'skeleton');
        });
    }, 2000);
}

// Show edit profile modal
async function showEditProfileModal() {
    const doctor = checkAuth();
    if (!doctor) return;
    
    try {
        await waitForFirebase();
        
        const { doc, getDoc } = window.firebaseServices;
        const doctorRef = doc(window.db, 'doctors', doctor.id);
        const doctorSnap = await getDoc(doctorRef);
        
        let doctorData = doctor;
        if (doctorSnap.exists()) {
            doctorData = { ...doctor, ...doctorSnap.data() };
        }
        
        // Populate form fields
        document.getElementById('doctorNameEdit').value = doctorData.name || '';
        document.getElementById('doctorSpecialtyEdit').value = doctorData.specialty || '';
        document.getElementById('doctorCityEdit').value = doctorData.city || '';
        document.getElementById('doctorFeeEdit').value = doctorData.fee || '';
        document.getElementById('doctorStartTimeEdit').value = doctorData.startTime || '';
        document.getElementById('doctorEndTimeEdit').value = doctorData.endTime || '';
        document.getElementById('doctorBioEdit').value = doctorData.bio || '';
        
        // Set working days
        const workingDays = doctorData.workingDays || [];
        document.querySelectorAll('.working-day-checkbox').forEach(checkbox => {
            checkbox.checked = workingDays.includes(checkbox.value);
        });
        
        showModal('editProfileModal');
    } catch (error) {
        console.error('Error loading doctor data for edit:', error);
        showNotification('Error loading profile data', 'error');
    }
}

// Close modal
function closeModal(modalId) {
    const modal = document.getElementById(modalId);
    modal.style.display = 'none';
    document.body.style.overflow = 'auto';
}

// Show modal
function showModal(modalId) {
    const modal = document.getElementById(modalId);
    modal.style.display = 'flex';
    document.body.style.overflow = 'hidden';
}

// Update doctor profile
async function updateDoctorProfile(formData) {
    const doctor = checkAuth();
    if (!doctor) return;
    
    try {
        await waitForFirebase();
        
        const { doc, updateDoc, ref, uploadBytes, getDownloadURL } = window.firebaseServices;
        const doctorRef = doc(window.db, 'doctors', doctor.id);
        
        let photoUrl = formData.photoUrl || '';
        
        // Handle photo upload if file is selected
        const photoFile = document.getElementById('doctorPhotoEdit').files[0];
        if (photoFile) {
            if (photoFile.size > 5 * 1024 * 1024) { // 5MB limit
                throw new Error('Photo size must be less than 5MB');
            }
            
            const photoRef = ref(window.storage, `doctors/${doctor.id}/profile.jpg`);
            const uploadResult = await uploadBytes(photoRef, photoFile);
            photoUrl = await getDownloadURL(uploadResult.ref);
        }
        
        const updateData = {
            name: formData.name,
            specialty: formData.specialty,
            city: formData.city,
            fee: parseInt(formData.fee),
            startTime: formData.startTime,
            endTime: formData.endTime,
            bio: formData.bio,
            workingDays: formData.workingDays,
            updatedAt: new Date()
        };
        
        if (photoUrl) {
            updateData.photoUrl = photoUrl;
        }
        
        await updateDoc(doctorRef, updateData);
        
        // Update localStorage
        const updatedDoctor = { ...doctor, ...updateData };
        localStorage.setItem('currentDoctor', JSON.stringify(updatedDoctor));
        
        // Reload doctor info on page
        await loadDoctorInfo();
        
        showNotification('Profile updated successfully!', 'success');
        closeModal('editProfileModal');
        
    } catch (error) {
        console.error('Error updating profile:', error);
        showNotification(`Error updating profile: ${error.message}`, 'error');
    }
}

// Initialize dashboard
function initDashboard() {
    console.log('🚀 Initializing dashboard...');
    // Load doctor information
    loadDoctorInfo();
    
    // Load statistics
    loadStatistics();
    
    // Setup edit profile form
    document.getElementById('editProfileForm').addEventListener('submit', function(e) {
        e.preventDefault();
        
        const formData = {
            name: document.getElementById('doctorNameEdit').value,
            specialty: document.getElementById('doctorSpecialtyEdit').value,
            city: document.getElementById('doctorCityEdit').value,
            fee: document.getElementById('doctorFeeEdit').value,
            startTime: document.getElementById('doctorStartTimeEdit').value,
            endTime: document.getElementById('doctorEndTimeEdit').value,
            bio: document.getElementById('doctorBioEdit').value,
            workingDays: Array.from(document.querySelectorAll('.working-day-checkbox:checked')).map(cb => cb.value)
        };
        
        updateDoctorProfile(formData);
    });
    
    // Add interactive effects
    addCardEffects();
    addRippleEffect();
    animateFAB();
    addParallaxEffect();
    addTypingEffect();
    addSmoothScroll();
    
    // Add entrance animations
    const sections = document.querySelectorAll('.hero-section, .profile-section, .quick-actions');
    sections.forEach((section, index) => {
        section.style.opacity = '0';
        section.style.transform = 'translateY(30px)';
        
        setTimeout(() => {
            section.style.transition = 'all 0.8s ease-out';
            section.style.opacity = '1';
            section.style.transform = 'translateY(0)';
        }, index * 200);
    });
    
    // Close modals when clicking outside
    document.addEventListener('click', function(e) {
        if (e.target.classList.contains('modal')) {
            closeModal(e.target.id);
        }
    });
}

// Call init function immediately and on DOM ready
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initDashboard);
} else {
    initDashboard();
}

// Add CSS for ripple effect
const style = document.createElement('style');
style.textContent = `
    .ripple {
        position: absolute;
        border-radius: 50%;
        background: rgba(255, 255, 255, 0.6);
        transform: scale(0);
        animation: ripple-animation 0.6s linear;
        pointer-events: none;
    }
    
    @keyframes ripple-animation {
        to {
            transform: scale(4);
            opacity: 0;
        }
    }
    
    .action-btn, .edit-btn, .fab {
        position: relative;
        overflow: hidden;
    }
`;
document.head.appendChild(style);

// Prevent back button after logout
window.addEventListener('pageshow', function(event) {
    if (event.persisted) {
        checkAuth();
    }
});

// Add keyboard shortcuts
document.addEventListener('keydown', function(e) {
    // Ctrl/Cmd + A for appointments
    if ((e.ctrlKey || e.metaKey) && e.key === 'a') {
        e.preventDefault();
        window.location.href = 'appointments.html';
    }
    
    // Ctrl/Cmd + L for logout
    if ((e.ctrlKey || e.metaKey) && e.key === 'l') {
        e.preventDefault();
        logout();
    }
});

// Add notification system
function showNotification(message, type = 'info') {
    const notification = document.createElement('div');
    notification.className = `notification ${type}`;
    notification.innerHTML = `
        <i class="fas fa-${type === 'success' ? 'check-circle' : type === 'error' ? 'exclamation-circle' : 'info-circle'}"></i>
        <span>${message}</span>
        <button onclick="this.parentElement.remove()" style="background: none; border: none; color: #9ca3af; cursor: pointer; padding: 4px;">
            <i class="fas fa-times"></i>
        </button>
    `;
    
    // Add notification styles
    notification.style.cssText = `
        position: fixed;
        top: 100px;
        right: 24px;
        background: white;
        padding: 16px 20px;
        border-radius: 12px;
        box-shadow: 0 8px 25px rgba(0,0,0,0.15);
        display: flex;
        align-items: center;
        gap: 12px;
        z-index: 10000;
        animation: slideInRight 0.3s ease-out;
        border-left: 4px solid ${type === 'success' ? '#10b981' : type === 'error' ? '#ef4444' : '#3b82f6'};
        max-width: 400px;
        font-family: 'Poppins', sans-serif;
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.animation = 'slideOutRight 0.3s ease-in';
        setTimeout(() => notification.remove(), 300);
    }, 5000);
}

// Add notification animations
const notificationStyle = document.createElement('style');
notificationStyle.textContent = `
    @keyframes slideInRight {
        from { transform: translateX(100%); opacity: 0; }
        to { transform: translateX(0); opacity: 1; }
    }
    
    @keyframes slideOutRight {
        from { transform: translateX(0); opacity: 1; }
        to { transform: translateX(100%); opacity: 0; }
    }
`;
document.head.appendChild(notificationStyle);
