# CCE106/L - FINAL PROJECT DOCUMENTATION
## MOBILE TECHNOLOGIES FINAL WRITTEN EXAM

**Project Title:** OrangeCrush  
**Version:** 1.0.0  
**Status:** Final Submission  

---

## 1. Application Overview

### 1.1 Application Title
**OrangeCrush: Multi-Tenant Rental Management Ecosystem**

### 1.2 Purpose and Objectives
The objective of OrangeCrush is to digitize and automate the car rental business model. It provides a centralized platform where multiple rental businesses (tenants) can manage their fleets while customers enjoy a streamlined mobile booking experience.

**Key Objectives:**
- **Automation:** Reduce manual paperwork for bookings and vehicle inspections.
- **Security:** Implement a mandatory KYC (Know Your Customer) process to verify driver identities.
- **Scalability:** Utilize a multi-tenant architecture to support unlimited business expansions.
- **Real-Time Synergy:** Ensure live data synchronization between the Admin Web Portal and the Customer Mobile App.

### 1.3 Target Users
1. **Rental Customers:** Tech-savvy individuals requiring on-demand vehicle rentals.
2. **Business Owners/Admins:** Operators managing day-to-day fleet logic and approvals.
3. **Operations Staff:** Employees responsible for physical vehicle inspections and handovers.

### 1.4 Problem Statement
Many local car rental businesses struggle with manual tracking systems which lead to scheduling errors, lack of verified documentation for renters, and difficulty in managing payment records. This results in operational inefficiencies and increased financial risk.

### 1.5 Type of Application
- **Mobile Application:** Primary interface for customers (built for Android & iOS).
- **Web Application:** Management dashboard for administrators and staff.

---

## 2. Software Requirements Specification (SRS)

### 2.1 Functional Requirements
- **FR1: Secure Authentication:** Users must authenticate via email/password; session persistence must be enabled.
- **FR2: KYC Management:** Customers must upload license photos; admins must be able to verify/reject these documents.
- **FR3: Real-Time Inventory:** The system must show only currently available vehicles based on real-time status.
- **FR4: Booking Lifecycle:** Support for booking states: `pending_payment`, `awaiting_approval`, `confirmed`, `active`, and `completed`.
- **FR5: Payment Tracking:** Support for GCash receipt uploads and manual admin verification.

### 2.2 Non-Functional Requirements
- **Reliability:** Data must be stored in high-availability Cloud Firestore clusters.
- **Performance:** UI state changes (like status updates) must reflect in under 500ms via Firestore streams.
- **Usability:** The interface must follow modern "Material Design 3" guidelines for intuitive navigation.

### 2.3 System Scope and Limitations
**Scope:** Covers the entire rental process from registration and KYC to booking, payment, and final vehicle return.
**Limitations:** Initial version requires manual verification of GCash payments by admins; automated banking API integration is not included in this release.

---

## 3. Application Development Process

### 3.1 Software Development Life Cycle (SDLC)
The project utilized an **Agile-Prototyping Model**.

### 3.2 Chosen Development Model: Prototyping
Developing a mobile application with complex state (like rental timelines) requires frequent visual validation. Prototyping allowed us to build functional UI mockups to test the "Milestone Tracker" logic before full backend integration.

### 3.3 Justification
- **Early Validation:** Stakeholders could test the "feel" of the booking flow early in the process.
- **Flutter Efficiency:** Flutter’s declarative UI makes it faster to build throwaway prototypes that can be easily evolved into production code.
- **Refinement:** Prototyping revealed the need for more granular "Inspection Logs" which were added mid-development.

---

## 4. UI/UX Design (Flutter-Based)

### 4.1 Wireframes and Screen Designs
OrangeCrush utilizes a clean, high-contrast monochrome aesthetic for the Admin portal and a vibrant, premium interface for the Mobile app.

*(Refer to wireframe images in Section 2)*

### 4.2 Navigation Flow
The application uses a **Bottom Navigation Bar** for customers and a **Persistent Sidebar** for admins.
- **Customer Flow:** Home → Vehicle Detail → Reservation → Payment → Tracking.
- **Admin Flow:** Stats Dashboard → Booking Table → Detailed View → Approval Actions.

### 4.3 Responsive and Adaptive Design
- **Responsive:** Used `MediaQuery` and `Expanded` widgets to ensure layouts adapt to various phone screen sizes (e.g., iPhone 13 vs. Pixel XL).
- **Adaptive:** The Admin portal uses a responsive grid that collapses into a single-column list when viewed on smaller viewports.

### 4.4 Widget Structure and Layout
- **Composition:** High level of widget decomposition for code reusability (e.g., `VehicleCard`, `StatusBadge`, `CustomTextField`).
- **Layouts:** Heavy use of `Column`, `Row`, and `Stack` for precise positioning of vehicle availability badges.
- **State Management:** Implementation of `Bloc` (or similar reactive patterns) for predictable UI state changes.

---

## 5. Firestore Database Design

### 5.1 Collections and Documents Structure
- **`users`:** Documents keyed by UID; stores PII and KYC status.
- **`vehicles`:** Stores technical specs, image URLs, and odometer readings.
- **`bookings`:** The core collection linking users to vehicles with rental timelines.

### 5.2 Data Fields and Relationships
- **Linkages:** `bookings` contains `userId` and `vehicleId` references.
- **Sub-collections/Arrays:** Payments and Inspections are stored as arrays of maps within the booking document for atomic updates.

### 5.3 Explanation of CRUD Operations
- **C:** `collection('bookings').add(...)` – triggered by customer.
- **R:** `collection('vehicles').where('status', '==', 'available').snapshots()` – real-time read.
- **U:** `doc(bookingId).update({'status': 'confirmed'})` – triggered by admin.
- **D:** Not allowed for bookings; "soft delete" (status = cancelled) for data integrity.

### 5.4 Data Flow
User Input (Mobile) → Repository Layer → Firestore Database → Real-Time Stream → Admin UI (Web).

---

## 6. REST API Integration

### 6.1 APIs Used
**Firebase Platform APIs:** Used for Authentication, Document Management, and Cloud Storage.

### 6.2 Sample Endpoints
- **POST /accounts:signUp:** Registering new customer accounts.
- **GET /documents/vehicles:** Fetching current fleet data.
- **PATCH /documents/bookings/{id}:** Updating rental milestones.

### 6.3 Request and Response Format
The API uses JSON exclusively. Request headers include `Authorization: Bearer <ID_TOKEN>`.

### 6.4 Purpose of API in System
To provide a secure, authenticated bridge between the Flutter frontend and the Firestore backend, ensuring data is only accessible to authorized roles.

---

## 7. Software Testing & Test Cases

### 7.1 Testing Strategies
1. **Unit Testing:** Validating price calculations (days * rate).
2. **Integration Testing:** Testing the KYC upload to Storage and update to Firestore.
3. **User Acceptance Testing (UAT):** Verifying the end-to-end booking flow with real users.

### 7.2 Test Case Table
| Test Case ID | Description | Input | Expected Output | Status |
|--------------|-------------|-------|-----------------|--------|
| TC-101 | Valid Login | Correct Credentials | Redirect to Dashboard | Passed |
| TC-102 | Invalid Login | Wrong Password | Show Error Alert | Passed |
| TC-103 | File Upload | JPG Image | Successfully stored in Cloud | Passed |
| TC-104 | KYC Restriction | Unverified User | Block "Book Now" Button | Passed |
| TC-105 | Live Update | Admin Status Change | Mobile UI updates instantly | Passed |

---

## 8. Application Metadata

- **App Name:** OrangeCrush
- **Version:** 1.0.0
- **Developer Name:** [Your Name / Group Name]
- **Platform:** Flutter (Cross-platform)
- **Description:** A SaaS-enabled car rental management system.
- **Permissions Required:**
  - `INTERNET`: For Cloud synchronization.
  - `CAMERA`: For Driver's License capture.
  - `READ_EXTERNAL_STORAGE`: For gallery access.

---

## 10. Documentation Quality
- **Review:** All sections reviewed for technical accuracy and grammatical consistency.
- **Structure:** Logical progression from concept (Overview) to implementation (Design/Database) to validation (Testing).
