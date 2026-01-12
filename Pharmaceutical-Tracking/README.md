# VaxChain - Decentralized Vaccine Supply Chain & Immunization Registry

## Overview

VaxChain is a comprehensive blockchain-based system built on the Stacks blockchain for managing vaccine distribution from manufacturer to patient. The smart contract ensures end-to-end traceability of vaccine batches, maintains cold chain compliance through continuous temperature monitoring, creates tamper-proof patient immunization records, and validates healthcare provider credentials.

## Key Features

- **Vaccine Batch Management**: Complete tracking of vaccine batches from manufacturing to administration
- **Cold Chain Monitoring**: Temperature compliance tracking with automated breach detection
- **Immunization Records**: Immutable patient vaccination history with dosing schedules
- **Provider Credentialing**: Healthcare provider verification and authorization
- **Facility Management**: Storage facility registration with capacity tracking
- **Regulatory Compliance**: Audit trail for public health authorities and regulatory bodies
- **Counterfeit Prevention**: Batch verification and tamper-proof record keeping

## Core Components

### Vaccine Batch Registry

Tracks comprehensive metadata for each vaccine batch:
- Manufacturing company and product name
- Production and expiration timestamps
- Remaining dose count
- Current storage temperature
- Operational status (active, compromised, etc.)
- Temperature breach count
- Storage facility assignment
- Additional notes

### Patient Immunization Registry

Maintains complete vaccination history:
- Up to 10 vaccination events per patient
- Batch identifier and vaccine product name
- Administration timestamp and dose number
- Administering provider and facility
- Next scheduled dose
- Adverse reaction reports
- Medical exemption documentation

### Healthcare Provider Registry

Verifies and tracks authorized providers:
- Professional role designation
- Affiliated facility
- Credential expiration timestamp

### Storage Facility Registry

Manages vaccine storage locations:
- Physical address
- Maximum storage capacity
- Current inventory count
- Environmental temperature logs (up to 100 readings)

## Constants and Parameters

### Cold Chain Requirements
- Minimum temperature: -70°C
- Maximum temperature: 8°C
- Temperature breach tolerance: 2 violations

### Dosing Schedule
- Minimum interval between doses: 21 days
- Maximum doses per patient: 4

### Validation
- Minimum text field length: 1 character
- Current blockchain height used for timestamp validation

## Error Codes

### Access Control
- `u100`: Unauthorized access
- `u112`: Admin-only operation
- `u116`: Invalid principal address
- `u117`: Self-transfer not allowed

### Batch Management
- `u101`: Invalid batch data
- `u102`: Batch already exists
- `u103`: Batch not found
- `u104`: Insufficient doses
- `u108`: Batch expired

### Patient Records
- `u105`: Invalid patient data
- `u106`: Patient already dosed
- `u110`: Maximum doses exceeded
- `u111`: Dose interval violation

### Environmental & Facility
- `u107`: Temperature violation
- `u109`: Invalid facility
- `u115`: Invalid capacity

### Data Validation
- `u113`: Invalid input data
- `u114`: Invalid expiration date

## Public Functions

### Administrative Functions

**transfer-administrative-control**
```clarity
(transfer-administrative-control (new-administrator-address principal))
```
Transfers administrative control to a new principal address. Only callable by current administrator.

**register-healthcare-provider**
```clarity
(register-healthcare-provider 
  (provider-principal-address principal)
  (professional-role-description (string-ascii 20))
  (affiliated-facility-name (string-ascii 100))
  (credential-expiration-date uint))
```
Registers a healthcare provider with credentials. Requires admin privileges.

**register-storage-facility**
```clarity
(register-storage-facility
  (facility-name (string-ascii 100))
  (physical-street-address (string-ascii 200))
  (maximum-dose-capacity uint))
```
Registers a vaccine storage facility. Requires admin privileges.

### Provider Functions

**register-vaccine-batch**
```clarity
(register-vaccine-batch
  (batch-unique-identifier (string-ascii 32))
  (manufacturer-company-name (string-ascii 50))
  (vaccine-product-designation (string-ascii 50))
  (manufacturing-completion-date uint)
  (product-expiration-date uint)
  (initial-dose-quantity uint)
  (storage-temperature-celsius int)
  (designated-storage-facility (string-ascii 100)))
```
Registers a new vaccine batch. Requires authorized provider credentials.

**update-batch-operational-status**
```clarity
(update-batch-operational-status
  (batch-unique-identifier (string-ascii 32))
  (new-status-designation (string-ascii 20)))
```
Updates the operational status of a vaccine batch. Requires authorized provider credentials.

**log-temperature-breach-event**
```clarity
(log-temperature-breach-event
  (batch-unique-identifier (string-ascii 32))
  (measured-temperature-celsius int))
```
Logs a temperature violation event. Automatically marks batch as compromised after tolerance threshold is exceeded.

**document-vaccination-administration**
```clarity
(document-vaccination-administration
  (patient-unique-identifier (string-ascii 32))
  (source-batch-identifier (string-ascii 32))
  (administration-location-name (string-ascii 100)))
```
Records a vaccination event and updates patient immunization record. Validates batch eligibility, dose intervals, and patient dose limits.

## Read-Only Functions

**retrieve-administrator-address**
Returns the current administrator principal.

**verify-provider-authorization**
```clarity
(verify-provider-authorization (provider-address principal))
```
Checks if a provider has valid, non-expired credentials.

**retrieve-batch-details**
```clarity
(retrieve-batch-details (batch-identifier (string-ascii 32)))
```
Returns complete metadata for a vaccine batch.

**retrieve-patient-immunization-record**
```clarity
(retrieve-patient-immunization-record (patient-identifier (string-ascii 32)))
```
Returns complete immunization history for a patient.

**retrieve-facility-details**
```clarity
(retrieve-facility-details (facility-name (string-ascii 100)))
```
Returns capacity and inventory information for a storage facility.

**verify-batch-administration-eligibility**
```clarity
(verify-batch-administration-eligibility (batch-identifier (string-ascii 32)))
```
Determines if a batch meets all criteria for safe administration (active status, available doses, not expired, within temperature breach tolerance).

## Validation Rules

### Batch Administration Eligibility
A batch is eligible for administration when:
- Operational status is "active"
- Remaining dose count is greater than 0
- Current blockchain height is less than or equal to expiration timestamp
- Temperature breach count is less than or equal to tolerance threshold (2)

### Dose Interval Enforcement
For doses after the first:
- Minimum 21 days must elapse between consecutive doses
- Enforced automatically during vaccination documentation

### Temperature Compliance
- Storage temperature must remain between -70°C and 8°C
- After 2 temperature breaches, batch is automatically marked as "compromised"

## Security Features

- Role-based access control (administrator vs. authorized providers)
- Principal validation to prevent zero-address transactions
- Self-transfer prevention for administrative control
- Credential expiration verification
- Comprehensive input validation on all text fields and numeric values
- Immutable audit trail for all vaccine and patient records

## Use Cases

### Public Health Authorities
- Track vaccine distribution across regions
- Monitor cold chain compliance
- Verify batch authenticity
- Generate compliance reports

### Healthcare Providers
- Document patient vaccinations
- Access immunization histories
- Verify batch eligibility before administration
- Report adverse reactions

### Patients
- Access complete immunization records
- Verify vaccine authenticity
- Track vaccination schedules

### Regulatory Bodies
- Audit vaccine supply chain
- Monitor temperature compliance
- Investigate adverse events
- Verify provider credentials