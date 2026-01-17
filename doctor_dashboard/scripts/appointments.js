// Real appointments data from Firebase
let appointments = [];
let patients = new Map(); // Cache for patient data

let currentFilter = 'all';
let currentView = 'card';
let filteredAppointments = [];
let currentDoctor = null;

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

// Initialize page
document.addEventListener('DOMContentLoaded', function() {
    currentDoctor = checkAuth();
    if (!currentDoctor) return;
    
    loadDoctorInfo();
    loadAppointments();
    setupEventListeners();
});

// Check authentication
function checkAuth() {
    const doctor = localStorage.getItem('currentDoctor');
    if (!doctor) {
        window.location.href = 'index.html';
        return null;
    }
    return JSON.parse(doctor);
}

// Logout function
function logout() {
    if (confirm('Are you sure you want to logout?')) {
        localStorage.removeItem('currentDoctor');
        window.location.href = 'index.html';
    }
}

// Load doctor information
function loadDoctorInfo() {
    document.getElementById('doctorName').textContent = currentDoctor.name;
    document.getElementById('doctorSpecialty').textContent = currentDoctor.specialty;
}

// Load appointments from Firebase with real-time updates
async function loadAppointments() {
    try {
        await waitForFirebase();
        
        const { collection, query, where, onSnapshot, orderBy } = window.firebaseServices;
        const appointmentsRef = collection(window.db, 'appointments');
        const doctorAppointmentsQuery = query(
            appointmentsRef, 
            where('doctorId', '==', currentDoctor.id),
            orderBy('date', 'desc')
        );
        
        // Set up real-time listener
        const unsubscribe = onSnapshot(doctorAppointmentsQuery, async (querySnapshot) => {
            appointments = [];
            
            // Process appointments and load patient data
            for (const doc of querySnapshot.docs) {
                const data = doc.data();
                const appointment = {
                    id: doc.id,
                    doctorId: data.doctorId,
                    patientId: data.patientId,
                    date: data.date.toDate ? data.date.toDate() : new Date(data.date),
                    startTime: data.startTime,
                    endTime: data.endTime,
                    fee: data.fee,
                    status: data.status,
                    paid: data.paid || false,
                    forOther: data.forOther || false,
                    otherPatient: data.otherPatient || null,
                    patientName: data.patientName || 'Unknown',
                    patientPhone: data.patientPhone || 'N/A',
                    createdAt: data.createdAt?.toDate ? data.createdAt.toDate() : new Date(),
                    updatedAt: data.updatedAt?.toDate ? data.updatedAt.toDate() : null,
                    // Computed fields for display
                    time: `${data.startTime} - ${data.endTime}`,
                    type: 'Consultation' // Default type
                };
                
                // Load additional patient data if needed
                await loadPatientData(appointment);
                appointments.push(appointment);
            }
            
            // Sort appointments by date and time
            appointments.sort((a, b) => {
                const dateComparison = b.date.getTime() - a.date.getTime();
                if (dateComparison !== 0) return dateComparison;
                return b.startTime.localeCompare(a.startTime);
            });
            
            filteredAppointments = appointments;
            updateFilterCounts();
            filterAppointments(currentFilter);
            
            // Hide loading state
            document.getElementById('loadingState').style.display = 'none';
            
            console.log(`✅ Loaded ${appointments.length} appointments for doctor ${currentDoctor.id}`);
            
            // Show notification for real-time updates (only after initial load)
            if (window.initialAppointmentsLoaded) {
                showNotification(`Appointments updated: ${appointments.length} total`, 'info');
            }
            window.initialAppointmentsLoaded = true;
        }, (error) => {
            console.error('Error in real-time appointments listener:', error);
            document.getElementById('loadingState').style.display = 'none';
            showNotification('Error loading appointments in real-time', 'error');
        });
        
        // Store unsubscribe function for cleanup
        window.appointmentsUnsubscribe = unsubscribe;
        
    } catch (error) {
        console.error('Error setting up appointments listener:', error);
        document.getElementById('loadingState').style.display = 'none';
        showNotification('Error loading appointments', 'error');
    }
}

// Load patient data for appointment
async function loadPatientData(appointment) {
    try {
        // If data is already available from appointment document, use it
        if (appointment.patientName && appointment.patientName !== 'Unknown') {
            // Data already available, just ensure phone format
            if (!appointment.patientPhone || appointment.patientPhone === 'N/A') {
                appointment.patientPhone = 'Not provided';
            }
            if (!appointment.patientEmail) {
                appointment.patientEmail = 'Not provided';
            }
            return;
        }
        
        if (appointment.forOther && appointment.otherPatient) {
            // For "other" appointments, use the stored patient data
            appointment.patientName = appointment.otherPatient.name || 'Unknown';
            appointment.patientPhone = appointment.otherPatient.phone || 'Not provided';
            appointment.patientEmail = appointment.otherPatient.email || 'Not provided';
        } else if (appointment.patientId) {
            // Check cache first
            if (patients.has(appointment.patientId)) {
                const patientData = patients.get(appointment.patientId);
                appointment.patientName = patientData.name || patientData.displayName || 'Unknown';
                appointment.patientPhone = patientData.phone || patientData.phoneNumber || 'Not provided';
                appointment.patientEmail = patientData.email || 'Not provided';
            } else {
                // Load from Firebase users collection
                const { doc, getDoc } = window.firebaseServices;
                const patientRef = doc(window.db, 'users', appointment.patientId);
                const patientSnap = await getDoc(patientRef);
                
                if (patientSnap.exists()) {
                    const patientData = patientSnap.data();
                    patients.set(appointment.patientId, patientData);
                    appointment.patientName = patientData.name || patientData.displayName || 'Unknown';
                    appointment.patientPhone = patientData.phone || patientData.phoneNumber || 'Not provided';
                    appointment.patientEmail = patientData.email || 'Not provided';
                } else {
                    // Fallback: use data from appointment if available
                    appointment.patientName = appointment.patientName || 'Unknown Patient';
                    appointment.patientPhone = appointment.patientPhone || 'Not provided';
                    appointment.patientEmail = appointment.patientEmail || 'Not provided';
                }
            }
        }
    } catch (error) {
        console.error('Error loading patient data:', error);
        // Use fallback data from appointment document
        appointment.patientName = appointment.patientName || 'Unknown Patient';
        appointment.patientPhone = appointment.patientPhone || 'Not provided';
        appointment.patientEmail = appointment.patientEmail || 'Not provided';
    }
}

// Update filter counts
function updateFilterCounts() {
    const today = new Date();
    const todayStr = today.toISOString().split('T')[0];
    
    document.getElementById('allCount').textContent = appointments.length;
    document.getElementById('todayCount').textContent = appointments.filter(apt => {
        const aptDate = apt.date.toISOString().split('T')[0];
        return aptDate === todayStr;
    }).length;
    document.getElementById('upcomingCount').textContent = appointments.filter(apt => {
        return apt.date >= today && (apt.status === 'confirmed' || apt.status === 'pending');
    }).length;
    document.getElementById('completedCount').textContent = appointments.filter(apt => apt.status === 'completed').length;
    document.getElementById('cancelledCount').textContent = appointments.filter(apt => apt.status === 'cancelled').length;
}

// Filter appointments
function filterAppointments(filter) {
    currentFilter = filter;
    const today = new Date();
    const todayStr = today.toISOString().split('T')[0];
    
    // Update active filter tab
    document.querySelectorAll('.filter-tab').forEach(tab => {
        tab.classList.remove('active');
    });
    document.querySelector(`[data-filter="${filter}"]`).classList.add('active');
    
    // Filter appointments based on selected filter
    switch(filter) {
        case 'all':
            filteredAppointments = appointments;
            document.getElementById('currentFilterTitle').textContent = 'All Appointments';
            break;
        case 'today':
            filteredAppointments = appointments.filter(apt => {
                const aptDate = apt.date.toISOString().split('T')[0];
                return aptDate === todayStr;
            });
            document.getElementById('currentFilterTitle').textContent = "Today's Appointments";
            break;
        case 'upcoming':
            filteredAppointments = appointments.filter(apt => {
                return apt.date >= today && (apt.status === 'confirmed' || apt.status === 'pending');
            });
            document.getElementById('currentFilterTitle').textContent = 'Upcoming Appointments';
            break;
        case 'completed':
            filteredAppointments = appointments.filter(apt => apt.status === 'completed');
            document.getElementById('currentFilterTitle').textContent = 'Completed Appointments';
            break;
        case 'cancelled':
            filteredAppointments = appointments.filter(apt => apt.status === 'cancelled');
            document.getElementById('currentFilterTitle').textContent = 'Cancelled Appointments';
            break;
    }
    
    renderAppointments();
}

// Search appointments
function searchAppointments() {
    const searchTerm = document.getElementById('searchInput').value.toLowerCase();
    const clearBtn = document.querySelector('.clear-search');
    
    if (searchTerm) {
        clearBtn.style.display = 'block';
        filteredAppointments = appointments.filter(apt => 
            (apt.patientName && apt.patientName.toLowerCase().includes(searchTerm)) ||
            (apt.patientPhone && apt.patientPhone.includes(searchTerm)) ||
            apt.id.toLowerCase().includes(searchTerm)
        );
    } else {
        clearBtn.style.display = 'none';
        filterAppointments(currentFilter);
        return;
    }
    
    renderAppointments();
}

// Clear search
function clearSearch() {
    document.getElementById('searchInput').value = '';
    document.querySelector('.clear-search').style.display = 'none';
    filterAppointments(currentFilter);
}

// Change view
function changeView(view) {
    currentView = view;
    
    // Update active view button
    document.querySelectorAll('.view-btn').forEach(btn => {
        btn.classList.remove('active');
    });
    document.querySelector(`[data-view="${view}"]`).classList.add('active');
    
    // Update grid class
    const grid = document.getElementById('appointmentsGrid');
    if (view === 'list') {
        grid.classList.add('list-view');
    } else {
        grid.classList.remove('list-view');
    }
}

// Render appointments
function renderAppointments() {
    const grid = document.getElementById('appointmentsGrid');
    const emptyState = document.getElementById('emptyState');
    const appointmentsCount = document.getElementById('appointmentsCount');
    
    appointmentsCount.textContent = `(${filteredAppointments.length})`;
    
    if (filteredAppointments.length === 0) {
        grid.style.display = 'none';
        emptyState.style.display = 'block';
        return;
    }
    
    grid.style.display = 'grid';
    emptyState.style.display = 'none';
    
    grid.innerHTML = filteredAppointments.map(appointment => `
        <div class="appointment-card" onclick="showAppointmentDetails('${appointment.id}')">
            <div class="appointment-header">
                <span class="appointment-id">#${appointment.id}</span>
                <span class="appointment-status status-${appointment.status}">
                    ${appointment.status}
                </span>
            </div>
            
            <div class="patient-info">
                <div class="patient-name">${appointment.patientName}</div>
                <div class="patient-phone">
                    <i class="fas fa-phone"></i>
                    ${appointment.patientPhone}
                </div>
            </div>
            
            <div class="appointment-time">
                <div class="time-info">
                    <i class="fas fa-calendar"></i>
                    ${formatDate(appointment.date)}
                </div>
                <div class="time-info">
                    <i class="fas fa-clock"></i>
                    ${appointment.time}
                </div>
            </div>
            
            <div class="appointment-type">${appointment.type}</div>
            
            <div class="appointment-actions">
                <button class="action-btn-small btn-view" onclick="event.stopPropagation(); showAppointmentDetails('${appointment.id}')">
                    <i class="fas fa-eye"></i>
                    View
                </button>
                <button class="action-btn-small btn-prescription" onclick="event.stopPropagation(); showPrescriptionModal('${appointment.id}')" style="background: rgba(139, 69, 19, 0.1); color: #8b4513;">
                    <i class="fas fa-prescription"></i>
                    Prescription
                </button>
                ${appointment.status === 'confirmed' ? `
                    <button class="action-btn-small btn-complete" onclick="event.stopPropagation(); completeAppointment('${appointment.id}')">
                        <i class="fas fa-check"></i>
                        Complete
                    </button>
                ` : ''}
                ${appointment.status !== 'completed' && appointment.status !== 'cancelled' ? `
                    <button class="action-btn-small btn-cancel" onclick="event.stopPropagation(); cancelAppointment('${appointment.id}')">
                        <i class="fas fa-times"></i>
                        Cancel
                    </button>
                ` : ''}
            </div>
        </div>
    `).join('');
}

// Format date
function formatDate(date) {
    // Handle both Date objects and date strings
    const dateObj = date instanceof Date ? date : new Date(date);
    const today = new Date();
    const tomorrow = new Date(today);
    tomorrow.setDate(tomorrow.getDate() + 1);
    
    // Normalize dates for comparison
    const normalizedDate = new Date(dateObj.getFullYear(), dateObj.getMonth(), dateObj.getDate());
    const normalizedToday = new Date(today.getFullYear(), today.getMonth(), today.getDate());
    const normalizedTomorrow = new Date(tomorrow.getFullYear(), tomorrow.getMonth(), tomorrow.getDate());
    
    if (normalizedDate.getTime() === normalizedToday.getTime()) {
        return 'Today';
    } else if (normalizedDate.getTime() === normalizedTomorrow.getTime()) {
        return 'Tomorrow';
    } else {
        return dateObj.toLocaleDateString('en-IN', { 
            weekday: 'short', 
            month: 'short', 
            day: 'numeric',
            year: dateObj.getFullYear() !== today.getFullYear() ? 'numeric' : undefined
        });
    }
}

// Show appointment details
function showAppointmentDetails(appointmentId) {
    const appointment = appointments.find(apt => apt.id === appointmentId);
    if (!appointment) return;
    
    const modal = document.getElementById('appointmentDetailsModal');
    const content = document.getElementById('appointmentDetailsContent');
    
    content.innerHTML = `
        <div style="padding: 32px;">
            <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 32px; margin-bottom: 32px;">
                <div>
                    <h4 style="color: #667eea; margin-bottom: 16px; font-size: 14px; text-transform: uppercase; letter-spacing: 0.5px;">Patient Information</h4>
                    <div style="background: #f8fafc; padding: 20px; border-radius: 12px;">
                        <div style="margin-bottom: 12px;">
                            <strong>Name:</strong> ${appointment.patientName}
                        </div>
                        <div style="margin-bottom: 12px;">
                            <strong>Phone:</strong> ${appointment.patientPhone}
                        </div>
                        <div>
                            <strong>Appointment ID:</strong> #${appointment.id}
                        </div>
                    </div>
                </div>
                
                <div>
                    <h4 style="color: #667eea; margin-bottom: 16px; font-size: 14px; text-transform: uppercase; letter-spacing: 0.5px;">Appointment Details</h4>
                    <div style="background: #f8fafc; padding: 20px; border-radius: 12px;">
                        <div style="margin-bottom: 12px;">
                            <strong>Date:</strong> ${formatDate(appointment.date)}
                        </div>
                        <div style="margin-bottom: 12px;">
                            <strong>Time:</strong> ${appointment.time}
                        </div>
                        <div style="margin-bottom: 12px;">
                            <strong>Type:</strong> ${appointment.type}
                        </div>
                        <div>
                            <strong>Status:</strong> 
                            <span class="appointment-status status-${appointment.status}" style="margin-left: 8px;">
                                ${appointment.status}
                            </span>
                        </div>
                    </div>
                </div>
            </div>
            
            ${appointment.notes ? `
                <div style="margin-bottom: 32px;">
                    <h4 style="color: #667eea; margin-bottom: 16px; font-size: 14px; text-transform: uppercase; letter-spacing: 0.5px;">Notes</h4>
                    <div style="background: #f8fafc; padding: 20px; border-radius: 12px;">
                        ${appointment.notes}
                    </div>
                </div>
            ` : ''}
            
            <div style="display: flex; gap: 12px; justify-content: flex-end;">
                ${appointment.status === 'confirmed' ? `
                    <button class="action-btn secondary" onclick="completeAppointment('${appointment.id}'); closeModal('appointmentDetailsModal')">
                        <i class="fas fa-check"></i>
                        Mark Complete
                    </button>
                ` : ''}
                ${appointment.status !== 'completed' && appointment.status !== 'cancelled' ? `
                    <button class="action-btn secondary" onclick="cancelAppointment('${appointment.id}'); closeModal('appointmentDetailsModal')" style="color: #ef4444; border-color: rgba(239, 68, 68, 0.2); background: rgba(239, 68, 68, 0.1);">
                        <i class="fas fa-times"></i>
                        Cancel
                    </button>
                ` : ''}
                <button class="action-btn primary" onclick="closeModal('appointmentDetailsModal')">
                    Close
                </button>
            </div>
        </div>
    `;
    
    showModal('appointmentDetailsModal');
}

// Complete appointment
async function completeAppointment(appointmentId) {
    try {
        await waitForFirebase();
        
        const { doc, updateDoc } = window.firebaseServices;
        const appointmentRef = doc(window.db, 'appointments', appointmentId);
        
        await updateDoc(appointmentRef, {
            status: 'completed',
            updatedAt: new Date()
        });
        
        // Update local data
        const appointment = appointments.find(apt => apt.id === appointmentId);
        if (appointment) {
            appointment.status = 'completed';
        }
        
        updateFilterCounts();
        filterAppointments(currentFilter);
        showNotification('Appointment marked as completed!', 'success');
        
    } catch (error) {
        console.error('Error completing appointment:', error);
        showNotification('Error completing appointment', 'error');
    }
}

// Cancel appointment
async function cancelAppointment(appointmentId) {
    if (confirm('Are you sure you want to cancel this appointment?')) {
        try {
            await waitForFirebase();
            
            const { doc, updateDoc } = window.firebaseServices;
            const appointmentRef = doc(window.db, 'appointments', appointmentId);
            
            await updateDoc(appointmentRef, {
                status: 'cancelled',
                updatedAt: new Date()
            });
            
            // Update local data
            const appointment = appointments.find(apt => apt.id === appointmentId);
            if (appointment) {
                appointment.status = 'cancelled';
            }
            
            updateFilterCounts();
            filterAppointments(currentFilter);
            showNotification('Appointment cancelled successfully!', 'success');
            
        } catch (error) {
            console.error('Error cancelling appointment:', error);
            showNotification('Error cancelling appointment', 'error');
        }
    }
}

// Show prescription modal
function showPrescriptionModal(appointmentId) {
    const appointment = appointments.find(apt => apt.id === appointmentId);
    if (!appointment) return;
    
    // Populate patient info
    document.getElementById('prescriptionPatientInfo').innerHTML = `
        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 16px;">
            <div>
                <strong>Patient:</strong> ${appointment.patientName}<br>
                <strong>Phone:</strong> ${appointment.patientPhone}
            </div>
            <div>
                <strong>Date:</strong> ${formatDate(appointment.date)}<br>
                <strong>Time:</strong> ${appointment.startTime}
            </div>
        </div>
    `;
    
    // Clear form
    document.getElementById('prescriptionForm').reset();
    document.getElementById('medicationsContainer').innerHTML = '';
    
    // Add one medication field by default
    addMedication();
    
    // Store appointment ID for saving
    document.getElementById('prescriptionForm').dataset.appointmentId = appointmentId;
    
    showModal('prescriptionModal');
}

// Add medication field
function addMedication() {
    const container = document.getElementById('medicationsContainer');
    const medicationIndex = container.children.length;
    
    const medicationDiv = document.createElement('div');
    medicationDiv.className = 'medication-item';
    medicationDiv.style.cssText = 'border: 1px solid #e5e7eb; border-radius: 12px; padding: 16px; margin-bottom: 12px; position: relative;';
    
    medicationDiv.innerHTML = `
        <button type="button" onclick="removeMedication(this)" style="position: absolute; top: 8px; right: 8px; background: #fee2e2; color: #dc2626; border: none; border-radius: 6px; width: 24px; height: 24px; cursor: pointer; display: flex; align-items: center; justify-content: center; font-size: 12px;">
            <i class="fas fa-times"></i>
        </button>
        
        <div class="form-row">
            <div class="form-group">
                <label>Medicine Name *</label>
                <input type="text" name="medicineName" required placeholder="e.g., Paracetamol">
            </div>
            <div class="form-group">
                <label>Dosage *</label>
                <input type="text" name="dosage" required placeholder="e.g., 500mg">
            </div>
        </div>
        
        <div class="form-row">
            <div class="form-group">
                <label>Frequency *</label>
                <select name="frequency" required>
                    <option value="">Select frequency</option>
                    <option value="Once daily">Once daily</option>
                    <option value="Twice daily">Twice daily</option>
                    <option value="Three times daily">Three times daily</option>
                    <option value="Four times daily">Four times daily</option>
                    <option value="As needed">As needed</option>
                </select>
            </div>
            <div class="form-group">
                <label>Duration</label>
                <input type="text" name="duration" placeholder="e.g., 7 days">
            </div>
        </div>
        
        <div class="form-group">
            <label>Instructions</label>
            <input type="text" name="instructions" placeholder="e.g., Take after meals">
        </div>
    `;
    
    container.appendChild(medicationDiv);
}

// Remove medication field
function removeMedication(button) {
    const container = document.getElementById('medicationsContainer');
    if (container.children.length > 1) {
        button.parentElement.remove();
    } else {
        showNotification('At least one medication is required', 'error');
    }
}

// Save prescription
async function savePrescription(formData) {
    try {
        await waitForFirebase();
        
        const { collection, addDoc } = window.firebaseServices;
        const appointmentId = document.getElementById('prescriptionForm').dataset.appointmentId;
        
        const prescriptionData = {
            appointmentId: appointmentId,
            doctorId: currentDoctor.id,
            patientId: appointments.find(apt => apt.id === appointmentId)?.patientId,
            diagnosis: formData.diagnosis,
            symptoms: formData.symptoms,
            medications: formData.medications,
            instructions: formData.instructions,
            followUpDate: formData.followUpDate ? new Date(formData.followUpDate) : null,
            doctorNotes: formData.doctorNotes,
            createdAt: new Date(),
            updatedAt: new Date()
        };
        
        const prescriptionsRef = collection(window.db, 'prescriptions');
        await addDoc(prescriptionsRef, prescriptionData);
        
        showNotification('Prescription saved successfully!', 'success');
        closeModal('prescriptionModal');
        
    } catch (error) {
        console.error('Error saving prescription:', error);
        showNotification('Error saving prescription', 'error');
    }
}

// Preview prescription
function previewPrescription() {
    const form = document.getElementById('prescriptionForm');
    const formData = new FormData(form);
    
    // Collect medications
    const medications = [];
    const medicationItems = document.querySelectorAll('.medication-item');
    
    medicationItems.forEach(item => {
        const name = item.querySelector('[name="medicineName"]').value;
        const dosage = item.querySelector('[name="dosage"]').value;
        const frequency = item.querySelector('[name="frequency"]').value;
        const duration = item.querySelector('[name="duration"]').value;
        const instructions = item.querySelector('[name="instructions"]').value;
        
        if (name && dosage && frequency) {
            medications.push({ name, dosage, frequency, duration, instructions });
        }
    });
    
    if (medications.length === 0) {
        showNotification('Please add at least one medication', 'error');
        return;
    }
    
    // Create preview window
    const previewWindow = window.open('', '_blank', 'width=800,height=600');
    const appointment = appointments.find(apt => apt.id === form.dataset.appointmentId);
    
    previewWindow.document.write(`
        <!DOCTYPE html>
        <html>
        <head>
            <title>Prescription Preview</title>
            <style>
                body { font-family: Arial, sans-serif; padding: 40px; line-height: 1.6; }
                .header { text-align: center; border-bottom: 2px solid #333; padding-bottom: 20px; margin-bottom: 30px; }
                .doctor-info { text-align: center; margin-bottom: 20px; }
                .patient-info { margin-bottom: 20px; }
                .prescription-content { margin-bottom: 20px; }
                .medications { margin-bottom: 20px; }
                .medication-item { margin-bottom: 15px; padding: 10px; border: 1px solid #ddd; border-radius: 5px; }
                .footer { margin-top: 40px; text-align: center; font-size: 12px; color: #666; }
                @media print { body { padding: 20px; } }
            </style>
        </head>
        <body>
            <div class="header">
                <h1>PRESCRIPTION</h1>
                <div class="doctor-info">
                    <h2>Dr. ${currentDoctor.name}</h2>
                    <p>${currentDoctor.specialty}</p>
                    <p>Date: ${new Date().toLocaleDateString()}</p>
                </div>
            </div>
            
            <div class="patient-info">
                <h3>Patient Information:</h3>
                <p><strong>Name:</strong> ${appointment.patientName}</p>
                <p><strong>Phone:</strong> ${appointment.patientPhone}</p>
                <p><strong>Date:</strong> ${formatDate(appointment.date)}</p>
            </div>
            
            <div class="prescription-content">
                <h3>Diagnosis:</h3>
                <p>${formData.get('prescriptionDiagnosis') || 'Not specified'}</p>
                
                ${formData.get('prescriptionSymptoms') ? `
                    <h3>Symptoms:</h3>
                    <p>${formData.get('prescriptionSymptoms')}</p>
                ` : ''}
                
                <h3>Medications:</h3>
                <div class="medications">
                    ${medications.map((med, index) => `
                        <div class="medication-item">
                            <strong>${index + 1}. ${med.name} - ${med.dosage}</strong><br>
                            Frequency: ${med.frequency}<br>
                            ${med.duration ? `Duration: ${med.duration}<br>` : ''}
                            ${med.instructions ? `Instructions: ${med.instructions}` : ''}
                        </div>
                    `).join('')}
                </div>
                
                ${formData.get('prescriptionInstructions') ? `
                    <h3>General Instructions:</h3>
                    <p>${formData.get('prescriptionInstructions')}</p>
                ` : ''}
                
                ${formData.get('prescriptionFollowUp') ? `
                    <h3>Follow-up:</h3>
                    <p>Next visit: ${new Date(formData.get('prescriptionFollowUp')).toLocaleDateString()}</p>
                ` : ''}
            </div>
            
            <div class="footer">
                <p>This prescription is generated electronically and is valid.</p>
                <p>For any queries, please contact the clinic.</p>
            </div>
            
            <script>
                window.onload = function() {
                    window.print();
                }
            </script>
        </body>
        </html>
    `);
    
    previewWindow.document.close();
}

// Show add appointment modal
function showAddAppointmentModal() {
    showModal('addAppointmentModal');
    
    // Set minimum date to today
    const today = new Date().toISOString().split('T')[0];
    document.getElementById('appointmentDate').min = today;
}

// Setup event listeners
function setupEventListeners() {
    // Add appointment form
    document.getElementById('addAppointmentForm').addEventListener('submit', function(e) {
        e.preventDefault();
        
        const newAppointment = {
            id: 'APT' + String(appointments.length + 1).padStart(3, '0'),
            patientName: document.getElementById('patientName').value,
            patientPhone: document.getElementById('patientPhone').value,
            date: document.getElementById('appointmentDate').value,
            time: document.getElementById('appointmentTime').value,
            type: document.getElementById('appointmentType').value,
            status: 'confirmed',
            notes: document.getElementById('appointmentNotes').value,
            doctorId: currentDoctor.id
        };
        
        appointments.push(newAppointment);
        updateFilterCounts();
        filterAppointments(currentFilter);
        closeModal('addAppointmentModal');
        
        // Reset form
        this.reset();
        
        showNotification('Appointment scheduled successfully!', 'success');
    });
    
    // Prescription form
    document.getElementById('prescriptionForm').addEventListener('submit', function(e) {
        e.preventDefault();
        
        // Collect medications
        const medications = [];
        const medicationItems = document.querySelectorAll('.medication-item');
        
        medicationItems.forEach(item => {
            const name = item.querySelector('[name="medicineName"]').value;
            const dosage = item.querySelector('[name="dosage"]').value;
            const frequency = item.querySelector('[name="frequency"]').value;
            const duration = item.querySelector('[name="duration"]').value;
            const instructions = item.querySelector('[name="instructions"]').value;
            
            if (name && dosage && frequency) {
                medications.push({ name, dosage, frequency, duration, instructions });
            }
        });
        
        if (medications.length === 0) {
            showNotification('Please add at least one medication', 'error');
            return;
        }
        
        const formData = {
            diagnosis: document.getElementById('prescriptionDiagnosis').value,
            symptoms: document.getElementById('prescriptionSymptoms').value,
            medications: medications,
            instructions: document.getElementById('prescriptionInstructions').value,
            followUpDate: document.getElementById('prescriptionFollowUp').value,
            doctorNotes: document.getElementById('prescriptionNotes').value
        };
        
        savePrescription(formData);
    });
    
    // Search input
    document.getElementById('searchInput').addEventListener('input', searchAppointments);
}

// Modal functions
function showModal(modalId) {
    const modal = document.getElementById(modalId);
    modal.classList.add('show');
    modal.style.display = 'flex';
    document.body.style.overflow = 'hidden';
}

function closeModal(modalId) {
    const modal = document.getElementById(modalId);
    modal.classList.remove('show');
    modal.style.display = 'none';
    document.body.style.overflow = 'auto';
}

    // Cleanup real-time listeners
    function cleanupListeners() {
        if (window.appointmentsUnsubscribe) {
            window.appointmentsUnsubscribe();
            console.log(' Cleaned up appointments listener');
        }
    }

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

    // Cleanup on page unload
    window.addEventListener('beforeunload', cleanupListeners);

    // Export appointments
    function exportAppointments() {
        const doctorAppointments = appointments.filter(apt => apt.doctorId === currentDoctor.id);
        const csvContent = "data:text/csv;charset=utf-8," 
        + "ID,Patient Name,Phone,Date,Time,Type,Status,Fee\n"
        + doctorAppointments.map(apt => 
            `${apt.id},"${apt.patientName}","${apt.patientPhone}",${formatDate(apt.date)},${apt.time},${apt.type},${apt.status},${apt.fee}`
        ).join("\n");
    
        const encodedUri = encodeURI(csvContent);
        const link = document.createElement("a");
        link.setAttribute("href", encodedUri);
        link.setAttribute("download", `appointments_${currentDoctor.id}_${new Date().toISOString().split('T')[0]}.csv`);
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        
        showNotification('Appointments exported successfully!', 'success');
    }

    // Notification animations CSS already added in dashboard.js

// Notification system
function showNotification(message, type = 'info') {
    const notification = document.createElement('div');
    notification.className = `notification ${type}`;
    notification.innerHTML = `
        <i class="fas fa-${type === 'success' ? 'check-circle' : type === 'error' ? 'exclamation-circle' : 'info-circle'}"></i>
        <span>${message}</span>
        <button onclick="this.parentElement.remove()">
            <i class="fas fa-times"></i>
        </button>
    `;
    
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
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.animation = 'slideOutRight 0.3s ease-in';
        setTimeout(() => notification.remove(), 300);
    }, 5000);
}

// Close modals when clicking outside
document.addEventListener('click', function(e) {
    if (e.target.classList.contains('modal')) {
        const modalId = e.target.id;
        closeModal(modalId);
    }
});

// Keyboard shortcuts
document.addEventListener('keydown', function(e) {
    // Escape to close modals
    if (e.key === 'Escape') {
        document.querySelectorAll('.modal.show').forEach(modal => {
            closeModal(modal.id);
        });
    }
    
    // Ctrl/Cmd + N for new appointment
    if ((e.ctrlKey || e.metaKey) && e.key === 'n') {
        e.preventDefault();
        showAddAppointmentModal();
    }
});

