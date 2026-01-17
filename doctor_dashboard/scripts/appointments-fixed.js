// COMPLETE WORKING APPOINTMENTS - FIXED VERSION
console.log('📅 Appointments script loading...');

let currentDoctor = null;
let appointmentsUnsubscribe = null;
let allAppointments = [];

// Check authentication
window.clearSearch = function clearSearch() {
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
        const maxWait = 10000;
        const start = Date.now();

        function check() {
            if (window.db && window.firebaseServices) {
                console.log('✅ Firebase ready for appointments!');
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

// @ts-nocheck
// Load appointments with real-time updates
async function exportAppointments() {
    console.log('📋 Loading appointments...');

    const doctor = clearSearch();
    if (!doctor) return;

    try {
        await waitForFirebase();

        // Clean up previous listener
        if (appointmentsUnsubscribe) {
            appointmentsUnsubscribe();
            appointmentsUnsubscribe = null;
        }

        // Use Firebase v8 syntax directly (without orderBy to avoid index requirement)
        const appointmentsRef = window.db.collection('appointments');
        const query = appointmentsRef.where('doctorId', '==', doctor.id);

        console.log('📡 Setting up appointments listener for:', doctor.id);

        appointmentsUnsubscribe = query.onSnapshot((snapshot) => {
            console.log('📨 Appointments data update received');

            allAppointments = [];
            snapshot.forEach((doc) => {
                const data = doc.data();
                allAppointments.push({
                    id: doc.id,
                    ...data,
                    date: data.date && data.date.toDate ? data.date.toDate() : new Date(data.date)
                });
            });

            // Sort appointments by date (newest first)
            allAppointments.sort((a, b) => new Date(b.date) - new Date(a.date));

            console.log('📋 Total appointments loaded:', allAppointments.length);
            displayAppointments(allAppointments);
            updateAppointmentStats();

        }, (error) => {
            console.error('❌ Appointments listener error:', error);
            displayAppointments([]);
        });

    } catch (error) {
        console.error('❌ Error setting up appointments listener:', error);
        displayAppointments([]);
    }
}

// Assign to window object for global access
window.exportAppointments = exportAppointments;

// Display appointments in UI
function displayAppointments(appointments) {
    console.log('🎨 Displaying appointments:', appointments.length);
    
    const container = document.getElementById('appointmentsGrid');
    if (!container) {
        console.warn('⚠️ Appointments container not found');
        return;
    }

    if (appointments.length === 0) {
        container.innerHTML = `
            <div class="no-appointments">
                <i class="fas fa-calendar-times"></i>
                <h3>No Appointments Found</h3>
                <p>You don't have any appointments yet.</p>
                <button class="btn-primary" onclick="showAddAppointmentModal()">
                    <i class="fas fa-plus"></i> Add New Appointment
                </button>
            </div>
        `;
        return;
    }

    const appointmentCards = appointments.map(appointment => {
        const date = new Date(appointment.date);
        const formattedDate = date.toLocaleDateString('en-US', {
            weekday: 'short',
            year: 'numeric',
            month: 'short',
            day: 'numeric'
        });
        const formattedTime = date.toLocaleTimeString('en-US', {
            hour: '2-digit',
            minute: '2-digit'
        });

        const statusClass = getStatusClass(appointment.status);
        const statusIcon = getStatusIcon(appointment.status);

        return `
            <div class="appointment-card ${statusClass}" data-id="${appointment.id}">
                <div class="appointment-header">
                    <div class="patient-info">
                        <h3>${appointment.patientName || 'Unknown Patient'}</h3>
                        <p class="patient-details">
                            <i class="fas fa-phone"></i> ${appointment.patientPhone || 'No phone'}
                            ${appointment.patientAge ? `<span class="age">Age: ${appointment.patientAge}</span>` : ''}
                        </p>
                    </div>
                    <div class="appointment-status">
                        <span class="status-badge ${statusClass}">
                            <i class="${statusIcon}"></i>
                            ${appointment.status || 'pending'}
                        </span>
                    </div>
                </div>
                
                <div class="appointment-details">
                    <div class="detail-item">
                        <i class="fas fa-calendar"></i>
                        <span>${formattedDate}</span>
                    </div>
                    <div class="detail-item">
                        <i class="fas fa-clock"></i>
                        <span>${formattedTime}</span>
                    </div>
                    ${appointment.reason ? `
                        <div class="detail-item">
                            <i class="fas fa-stethoscope"></i>
                            <span>${appointment.reason}</span>
                        </div>
                    ` : ''}
                </div>
                
                <div class="appointment-actions">
                    <button class="btn-action btn-view" onclick="viewAppointmentDetails('${appointment.id}')">
                        <i class="fas fa-eye"></i> View
                    </button>
                    <button class="btn-action btn-prescription" onclick="createPrescription('${appointment.id}')">
                        <i class="fas fa-prescription-bottle"></i> Prescription
                    </button>
                    ${appointment.status === 'pending' ? `
                        <button class="btn-action btn-confirm" onclick="confirmAppointment('${appointment.id}')">
                            <i class="fas fa-check"></i> Confirm
                        </button>
                    ` : ''}
                    <button class="btn-action btn-delete" onclick="deleteAppointment('${appointment.id}')">
                        <i class="fas fa-trash"></i> Delete
                    </button>
                </div>
            </div>
        `;
    }).join('');

    container.innerHTML = appointmentCards;
    console.log('✅ Appointments displayed successfully');
}

// Get status class for styling
function getStatusClass(status) {
    switch (status?.toLowerCase()) {
        case 'confirmed': return 'status-confirmed';
        case 'pending': return 'status-pending';
        case 'cancelled': return 'status-cancelled';
        case 'completed': return 'status-completed';
        default: return 'status-pending';
    }
}

// Get status icon
function getStatusIcon(status) {
    switch (status?.toLowerCase()) {
        case 'confirmed': return 'fas fa-check-circle';
        case 'pending': return 'fas fa-clock';
        case 'cancelled': return 'fas fa-times-circle';
        case 'completed': return 'fas fa-check-double';
        default: return 'fas fa-clock';
    }
}

// Update appointment statistics
function updateAppointmentStats() {
    const today = new Date();
    const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
    const todayEnd = new Date(todayStart.getTime() + 24 * 60 * 60 * 1000);

    const todayAppointments = allAppointments.filter(apt => {
        const aptDate = new Date(apt.date);
        return aptDate >= todayStart && aptDate < todayEnd;
    }).length;

    const pendingAppointments = allAppointments.filter(apt => 
        apt.status === 'pending'
    ).length;

    const confirmedAppointments = allAppointments.filter(apt => 
        apt.status === 'confirmed'
    ).length;

    // Update stats in UI
    updateStatElement('todayCount', todayAppointments);
    updateStatElement('pendingCount', pendingAppointments);
    updateStatElement('confirmedCount', confirmedAppointments);
    updateStatElement('totalCount', allAppointments.length);

    console.log('📊 Stats updated:', { todayAppointments, pendingAppointments, confirmedAppointments, total: allAppointments.length });
}

// Update individual stat element
function updateStatElement(elementId, value) {
    const element = document.getElementById(elementId);
    if (element) {
        element.textContent = value;
    }
}

// Confirm appointment
async function confirmAppointment(appointmentId) {
    try {
        await waitForFirebase();
        
        const appointmentRef = window.db.collection('appointments').doc(appointmentId);
        await appointmentRef.update({
            status: 'confirmed',
            updatedAt: new Date()
        });
        
        showNotification('Appointment confirmed successfully!', 'success');
        console.log('✅ Appointment confirmed:', appointmentId);
        
    } catch (error) {
        console.error('❌ Error confirming appointment:', error);
        showNotification('Error confirming appointment', 'error');
    }
}

// Delete appointment
async function deleteAppointment(appointmentId) {
    if (!confirm('Are you sure you want to delete this appointment?')) {
        return;
    }

    try {
        await waitForFirebase();
        
        const appointmentRef = window.db.collection('appointments').doc(appointmentId);
        await appointmentRef.delete();
        
        showNotification('Appointment deleted successfully!', 'success');
        console.log('✅ Appointment deleted:', appointmentId);
        
    } catch (error) {
        console.error('❌ Error deleting appointment:', error);
        showNotification('Error deleting appointment', 'error');
    }
}

// Show notification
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

// Filter appointments
window.filterAppointments = function filterAppointments(filterType) {
    let filteredAppointments = [...allAppointments];
    
    switch (filterType) {
        case 'today':
            const today = new Date();
            const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
            const todayEnd = new Date(todayStart.getTime() + 24 * 60 * 60 * 1000);
            filteredAppointments = allAppointments.filter(apt => {
                const aptDate = new Date(apt.date);
                return aptDate >= todayStart && aptDate < todayEnd;
            });
            break;
        case 'pending':
            filteredAppointments = allAppointments.filter(apt => apt.status === 'pending');
            break;
        case 'confirmed':
            filteredAppointments = allAppointments.filter(apt => apt.status === 'confirmed');
            break;
        case 'all':
        default:
            filteredAppointments = allAppointments;
            break;
    }
    
    displayAppointments(filteredAppointments);
    
    // Update active filter button
    document.querySelectorAll('.filter-btn').forEach(btn => btn.classList.remove('active'));
    document.querySelector(`[onclick="filterAppointments('${filterType}')"]`)?.classList.add('active');
}

// View appointment details
window.viewAppointmentDetails = async function viewAppointmentDetails(appointmentId) {
    const appointment = allAppointments.find(apt => apt.id === appointmentId);
    if (!appointment) return;

    const modal = document.getElementById('appointmentDetailsModal');
    const content = document.getElementById('appointmentDetailsContent');

    if (modal && content) {
        const date = new Date(appointment.date);

        // Fetch past prescriptions for this patient
        let prescriptionsHtml = '';
        try {
            const prescriptions = await fetchPatientPrescriptions(appointment.patientId, appointment.patientPhone, appointment.patientName);

            if (prescriptions.length > 0) {
                prescriptionsHtml = `
                    <div style="margin-top: 24px; padding-top: 20px; border-top: 2px solid #e5e7eb;">
                        <h3 style="color: #374151; margin: 0 0 16px 0; font-size: 18px; display: flex; align-items: center; gap: 8px;">
                            <i class="fas fa-prescription-bottle" style="color: #8b5cf6;"></i>
                            Past Prescriptions (${prescriptions.length})
                        </h3>
                        <div style="max-height: 300px; overflow-y: auto;">
                            ${prescriptions.map(prescription => `
                                <div style="background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 8px; padding: 16px; margin-bottom: 12px;">
                                    <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 12px;">
                                        <div>
                                            <h4 style="margin: 0 0 4px 0; color: #2d3748; font-size: 16px;">${prescription.diagnosis}</h4>
                                            <p style="margin: 0; color: #6b7280; font-size: 14px;">
                                                <i class="fas fa-calendar"></i> ${prescription.createdAt.toLocaleDateString()}
                                                ${prescription.followUpDate ? ` | <i class="fas fa-calendar-check"></i> Follow-up: ${prescription.followUpDate.toLocaleDateString()}` : ''}
                                            </p>
                                        </div>
                                        <span style="background: ${prescription.status === 'active' ? '#d1fae5' : '#fef3c7'}; color: ${prescription.status === 'active' ? '#065f46' : '#92400e'}; padding: 4px 8px; border-radius: 12px; font-size: 12px; font-weight: 600;">
                                            ${prescription.status}
                                        </span>
                                    </div>
                                    ${prescription.medications && prescription.medications.length > 0 ? `
                                        <div style="margin-bottom: 12px;">
                                            <h5 style="margin: 0 0 8px 0; color: #4a5568; font-size: 14px;">Medications:</h5>
                                            <div style="display: grid; gap: 6px;">
                                                ${prescription.medications.map(med => `
                                                    <div style="background: white; padding: 8px 12px; border-radius: 6px; border-left: 3px solid #8b5cf6; font-size: 13px;">
                                                        <strong>${med.name}</strong> - ${med.dosage}
                                                        ${med.frequency ? ` (${med.frequency})` : ''}
                                                        ${med.duration ? ` for ${med.duration}` : ''}
                                                    </div>
                                                `).join('')}
                                            </div>
                                        </div>
                                    ` : ''}
                                    ${prescription.symptoms ? `
                                        <div style="margin-bottom: 8px;">
                                            <p style="margin: 0; color: #6b7280; font-size: 13px;"><strong>Symptoms:</strong> ${prescription.symptoms}</p>
                                        </div>
                                    ` : ''}
                                    ${prescription.generalInstructions ? `
                                        <div style="background: #fef3c7; padding: 8px 12px; border-radius: 6px; border-left: 3px solid #f59e0b;">
                                            <p style="margin: 0; color: #92400e; font-size: 13px;"><strong>Instructions:</strong> ${prescription.generalInstructions}</p>
                                        </div>
                                    ` : ''}
                                </div>
                            `).join('')}
                        </div>
                    </div>
                `;
            } else {
                prescriptionsHtml = `
                    <div style="margin-top: 24px; padding-top: 20px; border-top: 2px solid #e5e7eb; text-align: center; color: #6b7280;">
                        <i class="fas fa-prescription-bottle" style="font-size: 3rem; color: #d1d5db; margin-bottom: 12px;"></i>
                        <h3 style="margin: 0 0 8px 0; color: #9ca3af;">No Past Prescriptions</h3>
                        <p style="margin: 0;">No previous prescriptions found for this patient.</p>
                    </div>
                `;
            }
        } catch (error) {
            console.error('Error fetching prescriptions:', error);
            prescriptionsHtml = `
                <div style="margin-top: 24px; padding-top: 20px; border-top: 2px solid #e5e7eb; text-align: center; color: #ef4444;">
                    <i class="fas fa-exclamation-triangle" style="font-size: 2rem; margin-bottom: 12px;"></i>
                    <h3 style="margin: 0 0 8px 0;">Error Loading Prescriptions</h3>
                    <p style="margin: 0;">Could not load prescription history. Please try again.</p>
                </div>
            `;
        }

        content.innerHTML = `
            <div class="appointment-details-section">
                <h3 style="color: #374151; margin: 0 0 16px 0; font-size: 18px; display: flex; align-items: center; gap: 8px;">
                    <i class="fas fa-calendar-alt" style="color: #3b82f6;"></i>
                    Appointment Details
                </h3>
                <div class="patient-details">
                    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 16px; margin-bottom: 16px;">
                        <div>
                            <p style="margin: 4px 0;"><strong>Patient:</strong> ${appointment.patientName}</p>
                            <p style="margin: 4px 0;"><strong>Phone:</strong> ${appointment.patientPhone}</p>
                            ${appointment.patientAge ? `<p style="margin: 4px 0;"><strong>Age:</strong> ${appointment.patientAge}</p>` : ''}
                        </div>
                        <div>
                            <p style="margin: 4px 0;"><strong>Date:</strong> ${date.toLocaleDateString()}</p>
                            <p style="margin: 4px 0;"><strong>Time:</strong> ${date.toLocaleTimeString()}</p>
                            <p style="margin: 4px 0;"><strong>Status:</strong> <span class="status-badge ${getStatusClass(appointment.status)}">${appointment.status}</span></p>
                        </div>
                    </div>
                    ${appointment.reason ? `<p style="margin: 8px 0; padding: 12px; background: #f3f4f6; border-radius: 6px;"><strong>Reason:</strong> ${appointment.reason}</p>` : ''}
                    ${appointment.notes ? `<p style="margin: 8px 0; padding: 12px; background: #fef3c7; border-radius: 6px; border-left: 3px solid #f59e0b;"><strong>Notes:</strong> ${appointment.notes}</p>` : ''}
                </div>
            </div>

            ${prescriptionsHtml}
        `;
        modal.style.display = 'flex';
    }
}

// Create prescription
window.createPrescription = function createPrescription(appointmentId) {
    const appointment = allAppointments.find(apt => apt.id === appointmentId);
    if (!appointment) return;
    
    const modal = document.getElementById('prescriptionModal');
    const patientInfo = document.getElementById('prescriptionPatientInfo');
    
    if (modal && patientInfo) {
        patientInfo.innerHTML = `
            <h4>${appointment.patientName}</h4>
            <p>Phone: ${appointment.patientPhone} | Date: ${new Date(appointment.date).toLocaleDateString()}</p>
        `;
        
        // Store current appointment ID for prescription
        window.currentPrescriptionAppointment = appointmentId;
        modal.style.display = 'flex';
    }
}

// Global variable to store medications
let currentMedications = [];

// Add medication to prescription (global scope)
window.addMedication = function addMedication() {
    const medicationId = 'med_' + Date.now();
    const medicationHtml = `
        <div class="medication-item" id="${medicationId}" style="background: #f9fafb; border: 1px solid #e5e7eb; border-radius: 8px; padding: 16px; margin-bottom: 12px;">
            <div class="medication-header" style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px;">
                <h4 style="margin: 0; color: #374151; font-size: 14px; font-weight: 600;">Medicine Details</h4>
                <button type="button" class="remove-medication" onclick="removeMedication('${medicationId}')" style="background: #ef4444; color: white; border: none; border-radius: 4px; padding: 4px 8px; cursor: pointer; font-size: 12px;">
                    <i class="fas fa-times"></i>
                </button>
            </div>
            
            <div class="form-row" style="display: grid; grid-template-columns: 2fr 1fr; gap: 12px; margin-bottom: 12px;">
                <div class="form-group">
                    <label style="display: block; margin-bottom: 4px; font-size: 12px; font-weight: 500; color: #6b7280;">Medicine Name *</label>
                    <input type="text" class="med-name" placeholder="Enter medicine name" required style="width: 100%; padding: 8px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px;">
                </div>
                <div class="form-group">
                    <label style="display: block; margin-bottom: 4px; font-size: 12px; font-weight: 500; color: #6b7280;">Dosage *</label>
                    <input type="text" class="med-dosage" placeholder="e.g., 500mg" required style="width: 100%; padding: 8px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px;">
                </div>
            </div>
            
            <div class="form-row" style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 12px; margin-bottom: 12px;">
                <div class="form-group">
                    <label style="display: block; margin-bottom: 4px; font-size: 12px; font-weight: 500; color: #6b7280;">Frequency *</label>
                    <select class="med-frequency" required style="width: 100%; padding: 8px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px;">
                        <option value="">Select frequency</option>
                        <option value="Once daily">Once daily</option>
                        <option value="Twice daily">Twice daily</option>
                        <option value="Three times daily">Three times daily</option>
                        <option value="Four times daily">Four times daily</option>
                        <option value="Every 4 hours">Every 4 hours</option>
                        <option value="Every 6 hours">Every 6 hours</option>
                        <option value="Every 8 hours">Every 8 hours</option>
                        <option value="Every 12 hours">Every 12 hours</option>
                        <option value="As needed">As needed</option>
                    </select>
                </div>
                <div class="form-group">
                    <label style="display: block; margin-bottom: 4px; font-size: 12px; font-weight: 500; color: #6b7280;">Duration</label>
                    <input type="text" class="med-duration" placeholder="e.g., 7 days" style="width: 100%; padding: 8px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px;">
                </div>
                <div class="form-group">
                    <label style="display: block; margin-bottom: 4px; font-size: 12px; font-weight: 500; color: #6b7280;">When to take</label>
                    <select class="med-timing" style="width: 100%; padding: 8px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px;">
                        <option value="">Select timing</option>
                        <option value="Before meals">Before meals</option>
                        <option value="After meals">After meals</option>
                        <option value="With meals">With meals</option>
                        <option value="Empty stomach">Empty stomach</option>
                        <option value="Bedtime">Bedtime</option>
                        <option value="Morning">Morning</option>
                        <option value="Evening">Evening</option>
                    </select>
                </div>
            </div>
            
            <div class="form-group">
                <label style="display: block; margin-bottom: 4px; font-size: 12px; font-weight: 500; color: #6b7280;">Special Instructions</label>
                <textarea class="med-instructions" rows="2" placeholder="Any special instructions for this medicine..." style="width: 100%; padding: 8px 12px; border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px; resize: vertical;"></textarea>
            </div>
        </div>
    `;
    
    document.getElementById('medicationsContainer').insertAdjacentHTML('beforeend', medicationHtml);
    console.log('✅ Medication form added:', medicationId);
}

// Remove medication from prescription (global scope)
window.removeMedication = function removeMedication(medicationId) {
    const medicationElement = document.getElementById(medicationId);
    if (medicationElement) {
        medicationElement.remove();
        console.log('✅ Medication removed:', medicationId);
    }
}

// Collect all medications data
function collectMedicationsData() {
    const medications = [];
    const medicationItems = document.querySelectorAll('.medication-item');
    
    medicationItems.forEach((item, index) => {
        const name = item.querySelector('.med-name').value.trim();
        const dosage = item.querySelector('.med-dosage').value.trim();
        const frequency = item.querySelector('.med-frequency').value;
        const duration = item.querySelector('.med-duration').value.trim();
        const timing = item.querySelector('.med-timing').value;
        const instructions = item.querySelector('.med-instructions').value.trim();
        
        if (name && dosage && frequency) {
            medications.push({
                id: index + 1,
                name,
                dosage,
                frequency,
                duration,
                timing,
                instructions,
                createdAt: new Date()
            });
        }
    });
    
    return medications;
}

// Save prescription with complete data (global scope)
window.savePrescription = async function savePrescription() {
    const appointmentId = window.currentPrescriptionAppointment;
    if (!appointmentId) {
        showNotification('No appointment selected', 'error');
        return;
    }
    
    const diagnosis = document.getElementById('prescriptionDiagnosis').value.trim();
    const symptoms = document.getElementById('prescriptionSymptoms').value.trim();
    const instructions = document.getElementById('prescriptionInstructions').value.trim();
    const followUpDate = document.getElementById('prescriptionFollowUp').value;
    const doctorNotes = document.getElementById('prescriptionNotes').value.trim();
    
    if (!diagnosis) {
        showNotification('Please enter diagnosis', 'error');
        return;
    }
    
    // Collect medications data
    const medications = collectMedicationsData();
    
    if (medications.length === 0) {
        if (!confirm('No medications added. Do you want to continue without medications?')) {
            return;
        }
    }
    
    try {
        await waitForFirebase();
        
        // Get appointment data for patient info
        const appointment = allAppointments.find(apt => apt.id === appointmentId);
        if (!appointment) {
            showNotification('Appointment not found', 'error');
            return;
        }
        
        const prescriptionData = {
            appointmentId,
            doctorId: currentDoctor.id,
            doctorName: currentDoctor.name,
            patientId: appointment.patientId || null, // Will be null for manual appointments
            patientName: appointment.patientName,
            patientPhone: appointment.patientPhone,
            patientAge: appointment.patientAge || null,
            diagnosis,
            symptoms,
            medications,
            generalInstructions: instructions,
            followUpDate: followUpDate ? new Date(followUpDate) : null,
            doctorNotes,
            createdAt: new Date(),
            updatedAt: new Date(),
            status: 'active'
        };
        
        console.log('💊 Saving prescription:', prescriptionData);
        console.log('📱 Patient phone being saved:', prescriptionData.patientPhone, typeof prescriptionData.patientPhone);
        
        // Save prescription to Firestore
        const prescriptionRef = await window.db.collection('prescriptions').add(prescriptionData);
        
        // Update appointment status to completed
        await window.db.collection('appointments').doc(appointmentId).update({
            status: 'completed',
            prescriptionCreated: true,
            prescriptionId: prescriptionRef.id,
            updatedAt: new Date()
        });
        
        showNotification('Prescription saved successfully!', 'success');
        document.getElementById('prescriptionModal').style.display = 'none';
        
        // Reset form and medications
        document.getElementById('prescriptionForm').reset();
        document.getElementById('medicationsContainer').innerHTML = '';
        currentMedications = [];
        
        console.log('✅ Prescription saved with ID:', prescriptionRef.id);
        
    } catch (error) {
        console.error('❌ Error saving prescription:', error);
        showNotification('Error saving prescription: ' + error.message, 'error');
    }
}

// Preview prescription before saving (global scope)
window.previewPrescription = function previewPrescription() {
    const appointmentId = window.currentPrescriptionAppointment;
    if (!appointmentId) return;
    
    const appointment = allAppointments.find(apt => apt.id === appointmentId);
    if (!appointment) return;
    
    const diagnosis = document.getElementById('prescriptionDiagnosis').value.trim();
    const symptoms = document.getElementById('prescriptionSymptoms').value.trim();
    const instructions = document.getElementById('prescriptionInstructions').value.trim();
    const medications = collectMedicationsData();
    
    let previewContent = `
        <div style="max-width: 600px; margin: 0 auto; padding: 20px; background: white; border-radius: 12px; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
            <div style="text-align: center; border-bottom: 2px solid #e5e7eb; padding-bottom: 16px; margin-bottom: 20px;">
                <h2 style="color: #1f2937; margin: 0;">Medical Prescription</h2>
                <p style="color: #6b7280; margin: 8px 0 0 0;">Dr. ${currentDoctor.name}</p>
                <p style="color: #9ca3af; margin: 4px 0 0 0; font-size: 14px;">${new Date().toLocaleDateString()}</p>
            </div>
            
            <div style="margin-bottom: 20px;">
                <h3 style="color: #374151; margin: 0 0 8px 0; font-size: 16px;">Patient Information</h3>
                <p style="margin: 4px 0; color: #4b5563;"><strong>Name:</strong> ${appointment.patientName}</p>
                <p style="margin: 4px 0; color: #4b5563;"><strong>Phone:</strong> ${appointment.patientPhone}</p>
                ${appointment.patientAge ? `<p style="margin: 4px 0; color: #4b5563;"><strong>Age:</strong> ${appointment.patientAge}</p>` : ''}
            </div>
            
            ${diagnosis ? `
                <div style="margin-bottom: 20px;">
                    <h3 style="color: #374151; margin: 0 0 8px 0; font-size: 16px;">Diagnosis</h3>
                    <p style="margin: 0; color: #4b5563; background: #f3f4f6; padding: 12px; border-radius: 8px;">${diagnosis}</p>
                </div>
            ` : ''}
            
            ${symptoms ? `
                <div style="margin-bottom: 20px;">
                    <h3 style="color: #374151; margin: 0 0 8px 0; font-size: 16px;">Symptoms</h3>
                    <p style="margin: 0; color: #4b5563; background: #f3f4f6; padding: 12px; border-radius: 8px;">${symptoms}</p>
                </div>
            ` : ''}
            
            ${medications.length > 0 ? `
                <div style="margin-bottom: 20px;">
                    <h3 style="color: #374151; margin: 0 0 12px 0; font-size: 16px;">Prescribed Medications</h3>
                    ${medications.map((med, index) => `
                        <div style="background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 8px; padding: 12px; margin-bottom: 8px;">
                            <h4 style="margin: 0 0 8px 0; color: #2d3748; font-size: 14px;">${index + 1}. ${med.name}</h4>
                            <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px; font-size: 13px; color: #4a5568;">
                                <p style="margin: 2px 0;"><strong>Dosage:</strong> ${med.dosage}</p>
                                <p style="margin: 2px 0;"><strong>Frequency:</strong> ${med.frequency}</p>
                                ${med.duration ? `<p style="margin: 2px 0;"><strong>Duration:</strong> ${med.duration}</p>` : ''}
                                ${med.timing ? `<p style="margin: 2px 0;"><strong>Timing:</strong> ${med.timing}</p>` : ''}
                            </div>
                            ${med.instructions ? `<p style="margin: 8px 0 0 0; font-size: 12px; color: #718096; font-style: italic;">${med.instructions}</p>` : ''}
                        </div>
                    `).join('')}
                </div>
            ` : ''}
            
            ${instructions ? `
                <div style="margin-bottom: 20px;">
                    <h3 style="color: #374151; margin: 0 0 8px 0; font-size: 16px;">General Instructions</h3>
                    <p style="margin: 0; color: #4b5563; background: #f3f4f6; padding: 12px; border-radius: 8px;">${instructions}</p>
                </div>
            ` : ''}
        </div>
    `;
    
    // Create preview modal
    const previewModal = document.createElement('div');
    previewModal.className = 'modal';
    previewModal.style.display = 'flex';
    previewModal.innerHTML = `
        <div class="modal-content large" style="max-width: 800px;">
            <div class="modal-header">
                <h3><i class="fas fa-eye"></i> Prescription Preview</h3>
                <button class="close-btn" onclick="this.closest('.modal').remove()">
                    <i class="fas fa-times"></i>
                </button>
            </div>
            <div style="max-height: 70vh; overflow-y: auto; padding: 20px;">
                ${previewContent}
            </div>
            <div class="modal-actions">
                <button type="button" class="action-btn secondary" onclick="this.closest('.modal').remove()">Close</button>
                <button type="button" class="action-btn primary" onclick="this.closest('.modal').remove(); savePrescription();">
                    <i class="fas fa-save"></i> Save Prescription
                </button>
            </div>
        </div>
    `;
    
    document.body.appendChild(previewModal);
}

// Fetch prescriptions for a patient (for patient app access)
async function fetchPatientPrescriptions(patientId, patientPhone, patientName) {
    try {
        await waitForFirebase();

        console.log('🔍 Fetching prescriptions for:', { patientId, patientPhone, patientName });

        let prescriptions = [];
        
        // PRIORITY 1: Try patientId first (Google account ID - most reliable)
        if (patientId && patientId !== 'null' && patientId !== null) {
            console.log('📋 Searching by patientId (Google Account):', patientId);
            try {
                // Try with orderBy first
                let query = window.db.collection('prescriptions').where('patientId', '==', patientId);
                let snapshot;
                
                try {
                    snapshot = await query.orderBy('createdAt', 'desc').get();
                } catch (indexError) {
                    console.log('⚠️ Index error, trying without orderBy:', indexError.message);
                    snapshot = await query.get();
                }
                
                snapshot.forEach(doc => {
                    const data = doc.data();
                    prescriptions.push({
                        id: doc.id,
                        ...data,
                        createdAt: data.createdAt.toDate(),
                        updatedAt: data.updatedAt.toDate(),
                        followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
                    });
                });
                
                // Sort manually if we didn't use orderBy
                if (prescriptions.length > 0) {
                    prescriptions.sort((a, b) => b.createdAt - a.createdAt);
                }
                
                console.log('📋 Found by patientId:', prescriptions.length);
                
                // If we found prescriptions by patientId, also search for any prescriptions 
                // with same phone/name but no patientId (legacy data)
                if (prescriptions.length > 0 && (patientPhone || patientName)) {
                    console.log('📋 Also searching for legacy prescriptions with same phone/name...');
                    try {
                        let legacyQuery;
                        if (patientPhone) {
                            legacyQuery = window.db.collection('prescriptions')
                                .where('patientPhone', '==', patientPhone)
                                .where('patientId', '==', null);
                        } else {
                            legacyQuery = window.db.collection('prescriptions')
                                .where('patientName', '==', patientName)
                                .where('patientId', '==', null);
                        }
                        
                        const legacySnapshot = await legacyQuery.get();
                        legacySnapshot.forEach(doc => {
                            const data = doc.data();
                            // Check if we already have this prescription
                            if (!prescriptions.find(p => p.id === doc.id)) {
                                prescriptions.push({
                                    id: doc.id,
                                    ...data,
                                    createdAt: data.createdAt.toDate(),
                                    updatedAt: data.updatedAt.toDate(),
                                    followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
                                });
                            }
                        });
                        
                        // Re-sort after adding legacy prescriptions
                        prescriptions.sort((a, b) => b.createdAt - a.createdAt);
                        console.log('📋 Total with legacy prescriptions:', prescriptions.length);
                    } catch (legacyError) {
                        console.log('⚠️ Error fetching legacy prescriptions:', legacyError.message);
                    }
                }
                
            } catch (error) {
                console.log('⚠️ Error querying by patientId:', error.message);
            }
        }
        
        // If no results and we have phone number, try phone search
        if (prescriptions.length === 0 && patientPhone) {
            console.log('📋 Searching by patientPhone:', patientPhone);
            try {
                // Try exact phone match first
                let query = window.db.collection('prescriptions').where('patientPhone', '==', patientPhone);
                let snapshot = await query.get();
                
                // If no results, try phone as string and number
                if (snapshot.empty) {
                    console.log('📋 Trying phone as string:', String(patientPhone));
                    query = window.db.collection('prescriptions').where('patientPhone', '==', String(patientPhone));
                    snapshot = await query.get();
                }
                
                if (snapshot.empty && !isNaN(patientPhone)) {
                    console.log('📋 Trying phone as number:', Number(patientPhone));
                    query = window.db.collection('prescriptions').where('patientPhone', '==', Number(patientPhone));
                    snapshot = await query.get();
                }
                
                snapshot.forEach(doc => {
                    const data = doc.data();
                    prescriptions.push({
                        id: doc.id,
                        ...data,
                        createdAt: data.createdAt.toDate(),
                        updatedAt: data.updatedAt.toDate(),
                        followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
                    });
                });
                console.log('📋 Found by patientPhone:', prescriptions.length);
            } catch (error) {
                console.log('⚠️ Error querying by patientPhone:', error.message);
            }
        }
        
        // If still no results and we have patient name, try name search
        if (prescriptions.length === 0 && patientName) {
            console.log('📋 Searching by patientName:', patientName);
            try {
                const query = window.db.collection('prescriptions').where('patientName', '==', patientName);
                const snapshot = await query.get();
                snapshot.forEach(doc => {
                    const data = doc.data();
                    prescriptions.push({
                        id: doc.id,
                        ...data,
                        createdAt: data.createdAt.toDate(),
                        updatedAt: data.updatedAt.toDate(),
                        followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
                    });
                });
                console.log('📋 Found by patientName:', prescriptions.length);
            } catch (error) {
                console.log('⚠️ Error querying by patientName:', error.message);
            }
        }
        
        // If still no results, try a broader search without orderBy to avoid index issues
        if (prescriptions.length === 0 && (patientPhone || patientName)) {
            console.log('📋 Trying broader search without orderBy...');
            try {
                let query;
                if (patientPhone) {
                    query = window.db.collection('prescriptions').where('patientPhone', '==', patientPhone);
                } else {
                    query = window.db.collection('prescriptions').where('patientName', '==', patientName);
                }
                
                const snapshot = await query.get();
                snapshot.forEach(doc => {
                    const data = doc.data();
                    prescriptions.push({
                        id: doc.id,
                        ...data,
                        createdAt: data.createdAt.toDate(),
                        updatedAt: data.updatedAt.toDate(),
                        followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
                    });
                });
                
                // Sort manually if we got results
                prescriptions.sort((a, b) => b.createdAt - a.createdAt);
                console.log('📋 Found by broader search:', prescriptions.length);
            } catch (error) {
                console.log('⚠️ Error in broader search:', error.message);
            }
        }
        
        // Last resort: fetch all prescriptions and filter locally (for debugging)
        if (prescriptions.length === 0 && (patientPhone || patientName)) {
            console.log('📋 Last resort: fetching all prescriptions and filtering locally...');
            try {
                const allSnapshot = await window.db.collection('prescriptions').get();
                const allPrescriptions = [];
                
                allSnapshot.forEach(doc => {
                    const data = doc.data();
                    allPrescriptions.push({
                        id: doc.id,
                        ...data,
                        createdAt: data.createdAt.toDate(),
                        updatedAt: data.updatedAt.toDate(),
                        followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
                    });
                });
                
                console.log('📋 Total prescriptions in database:', allPrescriptions.length);
                
                // Filter locally
                const filtered = allPrescriptions.filter(prescription => {
                    const phoneMatch = patientPhone && (
                        prescription.patientPhone === patientPhone ||
                        prescription.patientPhone === String(patientPhone) ||
                        prescription.patientPhone === Number(patientPhone) ||
                        String(prescription.patientPhone) === String(patientPhone)
                    );
                    const nameMatch = patientName && prescription.patientName === patientName;
                    
                    if (phoneMatch) {
                        console.log('📋 Phone match found:', prescription.patientPhone, 'vs', patientPhone);
                    }
                    if (nameMatch) {
                        console.log('📋 Name match found:', prescription.patientName, 'vs', patientName);
                    }
                    
                    return phoneMatch || nameMatch;
                });
                
                prescriptions = filtered.sort((a, b) => b.createdAt - a.createdAt);
                console.log('📋 Found by local filtering:', prescriptions.length);
                
            } catch (error) {
                console.log('⚠️ Error in local filtering:', error.message);
            }
        }

        console.log('📋 Total prescriptions found:', prescriptions.length);
        return prescriptions;

    } catch (error) {
        console.error('❌ Error fetching patient prescriptions:', error);
        // Return empty array instead of throwing error to prevent app crash
        return [];
    }
}

// Get prescription by ID (for patient app access)
async function getPrescriptionById(prescriptionId) {
    try {
        await waitForFirebase();
        
        const doc = await window.db.collection('prescriptions').doc(prescriptionId).get();
        
        if (!doc.exists) {
            throw new Error('Prescription not found');
        }
        
        const data = doc.data();
        return {
            id: doc.id,
            ...data,
            createdAt: data.createdAt.toDate(),
            updatedAt: data.updatedAt.toDate(),
            followUpDate: data.followUpDate ? data.followUpDate.toDate() : null
        };
        
    } catch (error) {
        console.error('❌ Error fetching prescription:', error);
        throw error;
    }
}

// Get medication reminders for a patient
function generateMedicationReminders(prescriptions) {
    const reminders = [];
    
    prescriptions.forEach(prescription => {
        if (prescription.status === 'active' && prescription.medications) {
            prescription.medications.forEach(medication => {
                if (medication.frequency && medication.name) {
                    const reminder = {
                        prescriptionId: prescription.id,
                        medicationName: medication.name,
                        dosage: medication.dosage,
                        frequency: medication.frequency,
                        timing: medication.timing,
                        instructions: medication.instructions,
                        patientName: prescription.patientName,
                        doctorName: prescription.doctorName,
                        createdAt: prescription.createdAt
                    };
                    
                    // Generate reminder times based on frequency
                    reminder.reminderTimes = generateReminderTimes(medication.frequency, medication.timing);
                    reminders.push(reminder);
                }
            });
        }
    });
    
    return reminders;
}

// Generate reminder times based on frequency
function generateReminderTimes(frequency, timing) {
    const times = [];
    
    switch (frequency.toLowerCase()) {
        case 'once daily':
            if (timing === 'Morning') times.push('08:00');
            else if (timing === 'Evening') times.push('20:00');
            else if (timing === 'Bedtime') times.push('22:00');
            else times.push('09:00');
            break;
            
        case 'twice daily':
            if (timing === 'Before meals') times.push('07:30', '19:30');
            else if (timing === 'After meals') times.push('09:00', '21:00');
            else times.push('08:00', '20:00');
            break;
            
        case 'three times daily':
            if (timing === 'Before meals') times.push('07:30', '12:30', '19:30');
            else if (timing === 'After meals') times.push('09:00', '14:00', '21:00');
            else times.push('08:00', '14:00', '20:00');
            break;
            
        case 'four times daily':
            times.push('08:00', '12:00', '16:00', '20:00');
            break;
            
        case 'every 4 hours':
            times.push('08:00', '12:00', '16:00', '20:00', '00:00', '04:00');
            break;
            
        case 'every 6 hours':
            times.push('08:00', '14:00', '20:00', '02:00');
            break;
            
        case 'every 8 hours':
            times.push('08:00', '16:00', '00:00');
            break;
            
        case 'every 12 hours':
            times.push('08:00', '20:00');
            break;
            
        default:
            times.push('09:00'); // Default time
    }
    
    return times;
}

// Add manual patient/appointment
window.showAddAppointmentModal = function showAddAppointmentModal() {
    const modal = document.getElementById('addAppointmentModal');
    if (modal) {
        // Set minimum date to today
        const today = new Date().toISOString().split('T')[0];
        const dateInput = document.getElementById('appointmentDate');
        if (dateInput) dateInput.min = today;
        
        modal.style.display = 'flex';
    }
}

// Save new appointment
async function saveNewAppointment() {
    const patientName = document.getElementById('patientName').value;
    const patientPhone = document.getElementById('patientPhone').value;
    const appointmentDate = document.getElementById('appointmentDate').value;
    const appointmentTime = document.getElementById('appointmentTime').value;
    const appointmentType = document.getElementById('appointmentType').value;
    const notes = document.getElementById('appointmentNotes').value;
    
    if (!patientName || !patientPhone || !appointmentDate || !appointmentTime) {
        showNotification('Please fill all required fields', 'error');
        return;
    }
    
    try {
        await waitForFirebase();
        
        const appointmentDateTime = new Date(`${appointmentDate}T${appointmentTime}`);
        
        const appointmentData = {
            patientName,
            patientPhone,
            date: appointmentDateTime,
            type: appointmentType,
            notes,
            status: 'confirmed',
            doctorId: currentDoctor.id,
            createdAt: new Date(),
            createdBy: 'doctor' // Manual entry
        };
        
        await window.db.collection('appointments').add(appointmentData);
        
        showNotification('Appointment added successfully!', 'success');
        document.getElementById('addAppointmentModal').style.display = 'none';
        
        // Reset form
        document.getElementById('addAppointmentForm').reset();
        
    } catch (error) {
        console.error('Error adding appointment:', error);
        showNotification('Error adding appointment', 'error');
    }
}

// Close modal
window.closeModal = function closeModal(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) modal.style.display = 'none';
}

// Logout function
window.logout = function logout() {
    if (confirm('Are you sure you want to logout?')) {
        // Clean up listeners
        if (appointmentsUnsubscribe) appointmentsUnsubscribe();
        
        localStorage.removeItem('currentDoctor');
        window.location.href = 'index.html';
    }
}

// Load doctor info for appointments page
async function loadDoctorInfoForAppointments() {
    const doctor = clearSearch();
    if (!doctor) return;

    try {
        await waitForFirebase();
        
        const doctorRef = window.db.collection('doctors').doc(doctor.id);
        doctorRef.onSnapshot((doc) => {
            if (doc.exists) {
                const data = doc.data();
                // Update navigation
                const navName = document.getElementById('doctorName');
                const navSpecialty = document.getElementById('doctorSpecialty');
                if (navName) navName.textContent = data.name || doctor.name;
                if (navSpecialty) navSpecialty.textContent = data.specialty || doctor.specialty;
            }
        });
    } catch (error) {
        console.error('Error loading doctor info:', error);
    }
}

// Hide loading state
function hideLoadingState() {
    const loadingState = document.getElementById('loadingState');
    if (loadingState) {
        loadingState.style.display = 'none';
    }
}

// Initialize appointments page
function initAppointments() {
    console.log('🚀 Initializing appointments page...');
    
    // Check if user is logged in
    if (!clearSearch()) return;
    
    // Load doctor info
    loadDoctorInfoForAppointments();
    
    // Load appointments
    exportAppointments();
    
    // Setup form event listeners
    setupFormEventListeners();
    
    // Hide loading after 2 seconds
    setTimeout(hideLoadingState, 2000);
    
    console.log('✅ Appointments page initialized');
}

// Setup form event listeners
function setupFormEventListeners() {
    // Prescription form submission
    const prescriptionForm = document.getElementById('prescriptionForm');
    if (prescriptionForm) {
        prescriptionForm.addEventListener('submit', function(e) {
            e.preventDefault();
            savePrescription();
        });
    }
    
    // Add appointment form submission
    const addAppointmentForm = document.getElementById('addAppointmentForm');
    if (addAppointmentForm) {
        addAppointmentForm.addEventListener('submit', function(e) {
            e.preventDefault();
            saveNewAppointment();
        });
    }
    
    console.log('✅ Form event listeners setup complete');
}

// Start appointments when DOM is ready
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initAppointments);
} else {
    initAppointments();
}

// Cleanup on page unload
window.addEventListener('beforeunload', () => {
    if (appointmentsUnsubscribe) appointmentsUnsubscribe();
});

// Add notification animations CSS
const style = document.createElement('style');
style.textContent = `
    @keyframes slideInRight {
        from { transform: translateX(100%); opacity: 0; }
        to { transform: translateX(0); opacity: 1; }
    }
    
    @keyframes slideOutRight {
        from { transform: translateX(0); opacity: 1; }
        to { transform: translateX(100%); opacity: 0; }
    }
    
    .no-appointments {
        text-align: center;
        padding: 60px 20px;
        color: #6b7280;
    }
    
    .no-appointments i {
        font-size: 4rem;
        margin-bottom: 1rem;
        color: #d1d5db;
    }
    
    .appointment-card {
        background: white;
        border-radius: 12px;
        padding: 20px;
        margin-bottom: 16px;
        box-shadow: 0 2px 8px rgba(0,0,0,0.1);
        border-left: 4px solid #e5e7eb;
        transition: all 0.3s ease;
    }
    
    .appointment-card:hover {
        transform: translateY(-2px);
        box-shadow: 0 4px 16px rgba(0,0,0,0.15);
    }
    
    .status-confirmed { border-left-color: #10b981; }
    .status-pending { border-left-color: #f59e0b; }
    .status-cancelled { border-left-color: #ef4444; }
    .status-completed { border-left-color: #8b5cf6; }
    
    .appointment-header {
        display: flex;
        justify-content: space-between;
        align-items: flex-start;
        margin-bottom: 16px;
    }
    
    .patient-info h3 {
        margin: 0 0 8px 0;
        color: #1f2937;
        font-size: 1.25rem;
    }
    
    .patient-details {
        margin: 0;
        color: #6b7280;
        font-size: 0.9rem;
    }
    
    .status-badge {
        padding: 6px 12px;
        border-radius: 20px;
        font-size: 0.8rem;
        font-weight: 600;
        text-transform: capitalize;
    }
    
    .status-badge.status-confirmed {
        background: #d1fae5;
        color: #065f46;
    }
    
    .status-badge.status-pending {
        background: #fef3c7;
        color: #92400e;
    }
    
    .status-badge.status-cancelled {
        background: #fee2e2;
        color: #991b1b;
    }
    
    .appointment-details {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
        gap: 12px;
        margin-bottom: 16px;
    }
    
    .detail-item {
        display: flex;
        align-items: center;
        gap: 8px;
        color: #4b5563;
        font-size: 0.9rem;
    }
    
    .detail-item i {
        width: 16px;
        color: #9ca3af;
    }
    
    .appointment-actions {
        display: flex;
        gap: 8px;
        flex-wrap: wrap;
    }
    
    .btn-action {
        padding: 8px 16px;
        border: none;
        border-radius: 6px;
        font-size: 0.85rem;
        cursor: pointer;
        transition: all 0.2s ease;
        display: flex;
        align-items: center;
        gap: 6px;
    }
    
    .btn-view {
        background: #6366f1;
        color: white;
    }
    
    .btn-prescription {
        background: #8b5cf6;
        color: white;
    }
    
    .btn-delete {
        background: #ef4444;
        color: white;
    }
    
    .btn-confirm {
        background: #10b981;
        color: white;
    }
    
    .btn-action:hover {
        transform: translateY(-1px);
        box-shadow: 0 2px 8px rgba(0,0,0,0.2);
    }
    
    .filter-btn {
        padding: 8px 16px;
        border: 2px solid #e5e7eb;
        background: white;
        border-radius: 8px;
        cursor: pointer;
        transition: all 0.2s ease;
        margin-right: 8px;
        margin-bottom: 8px;
    }
    
    .filter-btn.active,
    .filter-btn:hover {
        border-color: #3b82f6;
        background: #3b82f6;
        color: white;
    }
    
    /* Enhanced Modal Centering */
    .modal {
        display: none !important;
        position: fixed !important;
        top: 0 !important;
        left: 0 !important;
        width: 100% !important;
        height: 100% !important;
        background: rgba(0, 0, 0, 0.6) !important;
        z-index: 10000 !important;
        align-items: center !important;
        justify-content: center !important;
        padding: 20px !important;
        box-sizing: border-box !important;
    }
    
    .modal.show,
    .modal[style*="flex"] {
        display: flex !important;
    }
    
    .modal-content {
        position: relative !important;
        margin: auto !important;
        max-height: 90vh !important;
        overflow-y: auto !important;
        transform: translateY(0) !important;
    }
    
    .modal-content.large {
        max-width: 800px !important;
        width: 90% !important;
    }
    
    /* Ensure modal content is scrollable if too tall */
    @media (max-height: 700px) {
        .modal-content {
            max-height: 85vh !important;
        }
    }
`;
document.head.appendChild(style);

console.log('✅ Appointments script loaded successfully');
