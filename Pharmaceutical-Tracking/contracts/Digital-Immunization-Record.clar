;; VaxChain - Decentralized Vaccine Supply Chain & Immunization Registry Contract
;; 
;; A comprehensive blockchain-based system for managing vaccine distribution from
;; manufacturer to patient. This contract ensures end-to-end traceability of vaccine
;; batches, maintains cold chain compliance through continuous temperature monitoring,
;; creates tamper-proof patient immunization records, and validates healthcare provider
;; credentials. The platform prevents counterfeit vaccines, enforces evidence-based
;; dosing schedules, and provides an immutable audit trail for regulatory bodies and
;; public health authorities.

;; Principal address with administrative privileges over the contract
(define-data-var administrator-address principal tx-sender)

;; Error constants for access control and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ADMIN-ONLY (err u112))
(define-constant ERR-INVALID-PRINCIPAL (err u116))
(define-constant ERR-SELF-TRANSFER (err u117))

;; Error constants for vaccine batch management
(define-constant ERR-INVALID-BATCH-DATA (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-BATCH-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-DOSES (err u104))
(define-constant ERR-BATCH-EXPIRED (err u108))

;; Error constants for patient vaccination records
(define-constant ERR-INVALID-PATIENT-DATA (err u105))
(define-constant ERR-PATIENT-ALREADY-DOSED (err u106))
(define-constant ERR-MAX-DOSES-EXCEEDED (err u110))
(define-constant ERR-DOSE-INTERVAL-VIOLATION (err u111))

;; Error constants for cold chain and facility management
(define-constant ERR-TEMPERATURE-VIOLATION (err u107))
(define-constant ERR-INVALID-FACILITY (err u109))
(define-constant ERR-INVALID-CAPACITY (err u115))

;; Error constants for data validation
(define-constant ERR-INVALID-INPUT-DATA (err u113))
(define-constant ERR-INVALID-EXPIRATION (err u114))

;; Cold chain temperature boundaries in Celsius for proper vaccine storage
(define-constant cold-chain-minimum-celsius (- 70))
(define-constant cold-chain-maximum-celsius 8)

;; Minimum days between consecutive vaccine doses based on clinical guidelines
(define-constant minimum-days-between-doses u21)

;; Maximum doses allowed per patient to prevent over-vaccination
(define-constant patient-dose-limit u4)

;; Minimum character count for text field validation
(define-constant text-minimum-length u1)

;; Maximum temperature violations before batch is marked compromised
(define-constant breach-tolerance-threshold u2)

;; Current blockchain timestamp for expiration and scheduling calculations
(define-constant blockchain-current-height block-height)

;; Zero address used for principal validation checks
(define-constant zero-principal-address 'SP000000000000000000002Q6VF78)

;; Comprehensive vaccine batch tracking with manufacturing and storage metadata
(define-map vaccine-batch-registry
    { batch-identifier: (string-ascii 32) }
    {
        manufacturing-company: (string-ascii 50),
        vaccine-product-name: (string-ascii 50),
        production-timestamp: uint,
        expiration-timestamp: uint,
        remaining-dose-count: uint,
        current-storage-temperature: int,
        operational-status: (string-ascii 20),
        temperature-breach-count: uint,
        storage-facility-name: (string-ascii 100),
        additional-notes: (string-ascii 500)
    }
)

;; Complete patient immunization history with dosing schedule and adverse events
(define-map patient-immunization-registry
    { patient-unique-identifier: (string-ascii 32) }
    {
        vaccination-event-history: (list 10 {
            source-batch-identifier: (string-ascii 32),
            administration-timestamp: uint,
            vaccine-product-name: (string-ascii 50),
            dose-number-in-series: uint,
            administering-provider: principal,
            administration-facility: (string-ascii 100),
            next-dose-scheduled-timestamp: (optional uint)
        }),
        cumulative-dose-count: uint,
        adverse-reaction-reports: (list 5 (string-ascii 200)),
        medical-exemption-justification: (optional (string-ascii 200))
    }
)

;; Healthcare provider credential verification and facility association
(define-map healthcare-provider-registry
    principal
    {
        professional-role: (string-ascii 20),
        affiliated-facility-name: (string-ascii 100),
        credential-expiration-timestamp: uint
    }
)

;; Storage facility capacity tracking and environmental monitoring
(define-map vaccine-storage-facility-registry
    (string-ascii 100)
    {
        physical-location-address: (string-ascii 200),
        maximum-storage-capacity: uint,
        current-vaccine-inventory: uint,
        environmental-temperature-log: (list 100 {
            measurement-timestamp: uint,
            recorded-temperature-celsius: int
        })
    }
)

;; Verify whether transaction sender has administrative privileges
(define-private (verify-administrator-access)
    (is-eq tx-sender (var-get administrator-address))
)

;; Validate that short text fields contain minimum required characters
(define-private (validate-short-text-field (text-input (string-ascii 32)))
    (> (len text-input) text-minimum-length)
)

;; Validate that medium text fields contain minimum required characters
(define-private (validate-medium-text-field (text-input (string-ascii 50)))
    (> (len text-input) text-minimum-length)
)

;; Validate that standard text fields contain minimum required characters
(define-private (validate-standard-text-field (text-input (string-ascii 100)))
    (> (len text-input) text-minimum-length)
)

;; Validate that long text fields contain minimum required characters
(define-private (validate-long-text-field (text-input (string-ascii 200)))
    (> (len text-input) text-minimum-length)
)

;; Validate that role text fields contain minimum required characters
(define-private (validate-role-text-field (text-input (string-ascii 20)))
    (> (len text-input) text-minimum-length)
)

;; Verify that timestamp represents a future date beyond current blockchain height
(define-private (verify-future-timestamp (timestamp-value uint))
    (> timestamp-value blockchain-current-height)
)

;; Verify that quantity value is greater than zero
(define-private (verify-positive-quantity (quantity-value uint))
    (> quantity-value u0)
)

;; Verify that principal address is not the zero address
(define-private (verify-valid-principal-address (address-to-check principal))
    (not (is-eq address-to-check zero-principal-address))
)

;; Retrieve the principal address of the current contract administrator
(define-read-only (retrieve-administrator-address)
    (ok (var-get administrator-address))
)

;; Check whether a healthcare provider has valid, non-expired credentials
(define-read-only (verify-provider-authorization (provider-address principal))
    (match (map-get? healthcare-provider-registry provider-address)
        provider-credentials (>= (get credential-expiration-timestamp provider-credentials) blockchain-current-height)
        false
    )
)

;; Retrieve complete metadata and status information for a vaccine batch
(define-read-only (retrieve-batch-details (batch-identifier (string-ascii 32)))
    (map-get? vaccine-batch-registry {batch-identifier: batch-identifier})
)

;; Retrieve complete immunization history and medical records for a patient
(define-read-only (retrieve-patient-immunization-record (patient-identifier (string-ascii 32)))
    (map-get? patient-immunization-registry {patient-unique-identifier: patient-identifier})
)

;; Retrieve capacity and inventory information for a storage facility
(define-read-only (retrieve-facility-details (facility-name (string-ascii 100)))
    (map-get? vaccine-storage-facility-registry facility-name)
)

;; Determine whether a vaccine batch meets all criteria for safe administration
(define-read-only (verify-batch-administration-eligibility (batch-identifier (string-ascii 32)))
    (match (map-get? vaccine-batch-registry {batch-identifier: batch-identifier})
        batch-metadata (and
            (is-eq (get operational-status batch-metadata) "active")
            (> (get remaining-dose-count batch-metadata) u0)
            (<= blockchain-current-height (get expiration-timestamp batch-metadata))
            (<= (get temperature-breach-count batch-metadata) breach-tolerance-threshold))
        false
    )
)

;; Transfer administrative control to a new principal address
(define-public (transfer-administrative-control (new-administrator-address principal))
    (begin
        ;; Verify caller has current administrative privileges
        (asserts! (verify-administrator-access) ERR-ADMIN-ONLY)
        ;; Ensure new administrator address is valid and not zero address
        (asserts! (verify-valid-principal-address new-administrator-address) ERR-INVALID-PRINCIPAL)
        ;; Prevent transferring administration to same address
        (asserts! (not (is-eq tx-sender new-administrator-address)) ERR-SELF-TRANSFER)
        (ok (var-set administrator-address new-administrator-address))
    )
)

;; Register a healthcare provider with professional credentials and facility assignment
(define-public (register-healthcare-provider
    (provider-principal-address principal)
    (professional-role-description (string-ascii 20))
    (affiliated-facility-name (string-ascii 100))
    (credential-expiration-date uint))
    (begin
        ;; Verify caller has administrative privileges
        (asserts! (verify-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        ;; Ensure provider principal address is valid
        (asserts! (verify-valid-principal-address provider-principal-address) ERR-INVALID-PRINCIPAL)
        ;; Validate professional role description meets length requirements
        (asserts! (validate-role-text-field professional-role-description) ERR-INVALID-INPUT-DATA)
        ;; Validate facility name meets length requirements
        (asserts! (validate-standard-text-field affiliated-facility-name) ERR-INVALID-INPUT-DATA)
        ;; Ensure credential expiration is set for future date
        (asserts! (verify-future-timestamp credential-expiration-date) ERR-INVALID-EXPIRATION)
        (ok (map-set healthcare-provider-registry
            provider-principal-address
            {
                professional-role: professional-role-description,
                affiliated-facility-name: affiliated-facility-name,
                credential-expiration-timestamp: credential-expiration-date
            }))
    )
)

;; Register a vaccine storage facility with capacity and location information
(define-public (register-storage-facility
    (facility-name (string-ascii 100))
    (physical-street-address (string-ascii 200))
    (maximum-dose-capacity uint))
    (begin
        ;; Verify caller has administrative privileges
        (asserts! (verify-administrator-access) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate facility name meets length requirements
        (asserts! (validate-standard-text-field facility-name) ERR-INVALID-INPUT-DATA)
        ;; Validate physical address meets length requirements
        (asserts! (validate-long-text-field physical-street-address) ERR-INVALID-INPUT-DATA)
        ;; Ensure storage capacity is positive value
        (asserts! (verify-positive-quantity maximum-dose-capacity) ERR-INVALID-CAPACITY)
        (ok (map-set vaccine-storage-facility-registry
            facility-name
            {
                physical-location-address: physical-street-address,
                maximum-storage-capacity: maximum-dose-capacity,
                current-vaccine-inventory: u0,
                environmental-temperature-log: (list)
            }))
    )
)

;; Register a new vaccine batch with manufacturing details and storage parameters
(define-public (register-vaccine-batch
    (batch-unique-identifier (string-ascii 32))
    (manufacturer-company-name (string-ascii 50))
    (vaccine-product-designation (string-ascii 50))
    (manufacturing-completion-date uint)
    (product-expiration-date uint)
    (initial-dose-quantity uint)
    (storage-temperature-celsius int)
    (designated-storage-facility (string-ascii 100)))
    (begin
        ;; Verify caller is authorized healthcare provider
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate batch identifier meets length requirements
        (asserts! (validate-short-text-field batch-unique-identifier) ERR-INVALID-INPUT-DATA)
        ;; Validate manufacturer name meets length requirements
        (asserts! (validate-medium-text-field manufacturer-company-name) ERR-INVALID-INPUT-DATA)
        ;; Validate vaccine product name meets length requirements
        (asserts! (validate-medium-text-field vaccine-product-designation) ERR-INVALID-INPUT-DATA)
        ;; Validate storage facility name meets length requirements
        (asserts! (validate-standard-text-field designated-storage-facility) ERR-INVALID-INPUT-DATA)
        ;; Ensure batch identifier is unique and not already registered
        (asserts! (is-none (map-get? vaccine-batch-registry {batch-identifier: batch-unique-identifier})) ERR-BATCH-ALREADY-EXISTS)
        ;; Ensure initial dose quantity is positive value
        (asserts! (verify-positive-quantity initial-dose-quantity) ERR-INVALID-BATCH-DATA)
        ;; Ensure expiration date is set for future date
        (asserts! (verify-future-timestamp product-expiration-date) ERR-INVALID-EXPIRATION)
        ;; Ensure expiration occurs after manufacturing date
        (asserts! (> product-expiration-date manufacturing-completion-date) ERR-INVALID-BATCH-DATA)
        ;; Validate temperature falls within acceptable cold chain range
        (asserts! (and (>= storage-temperature-celsius cold-chain-minimum-celsius)
                      (<= storage-temperature-celsius cold-chain-maximum-celsius))
                 ERR-TEMPERATURE-VIOLATION)
        
        (ok (map-set vaccine-batch-registry
            {batch-identifier: batch-unique-identifier}
            {
                manufacturing-company: manufacturer-company-name,
                vaccine-product-name: vaccine-product-designation,
                production-timestamp: manufacturing-completion-date,
                expiration-timestamp: product-expiration-date,
                remaining-dose-count: initial-dose-quantity,
                current-storage-temperature: storage-temperature-celsius,
                operational-status: "active",
                temperature-breach-count: u0,
                storage-facility-name: designated-storage-facility,
                additional-notes: ""
            }))
    )
)

;; Update the operational status of an existing vaccine batch
(define-public (update-batch-operational-status
    (batch-unique-identifier (string-ascii 32))
    (new-status-designation (string-ascii 20)))
    (begin
        ;; Verify caller is authorized healthcare provider
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate batch identifier meets length requirements
        (asserts! (validate-short-text-field batch-unique-identifier) ERR-INVALID-INPUT-DATA)
        ;; Validate status designation meets length requirements
        (asserts! (validate-role-text-field new-status-designation) ERR-INVALID-INPUT-DATA)
        (match (map-get? vaccine-batch-registry {batch-identifier: batch-unique-identifier})
            existing-batch-data (ok (map-set vaccine-batch-registry
                {batch-identifier: batch-unique-identifier}
                (merge existing-batch-data {operational-status: new-status-designation})))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Log a temperature violation event for cold chain monitoring and compliance
(define-public (log-temperature-breach-event
    (batch-unique-identifier (string-ascii 32))
    (measured-temperature-celsius int))
    (begin
        ;; Verify caller is authorized healthcare provider
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate batch identifier meets length requirements
        (asserts! (validate-short-text-field batch-unique-identifier) ERR-INVALID-INPUT-DATA)
        (match (map-get? vaccine-batch-registry {batch-identifier: batch-unique-identifier})
            existing-batch-data (ok (map-set vaccine-batch-registry
                {batch-identifier: batch-unique-identifier}
                (merge existing-batch-data {
                    temperature-breach-count: (+ (get temperature-breach-count existing-batch-data) u1),
                    operational-status: (if (> (get temperature-breach-count existing-batch-data) breach-tolerance-threshold)
                                          "compromised"
                                          (get operational-status existing-batch-data))
                })))
            ERR-BATCH-NOT-FOUND
        )
    )
)

;; Document a vaccination event including dose administration and patient record update
(define-public (document-vaccination-administration
    (patient-unique-identifier (string-ascii 32))
    (source-batch-identifier (string-ascii 32))
    (administration-location-name (string-ascii 100)))
    (begin
        ;; Verify caller is authorized healthcare provider
        (asserts! (verify-provider-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        ;; Validate patient identifier meets length requirements
        (asserts! (validate-short-text-field patient-unique-identifier) ERR-INVALID-PATIENT-DATA)
        ;; Validate batch identifier meets length requirements
        (asserts! (validate-short-text-field source-batch-identifier) ERR-INVALID-INPUT-DATA)
        ;; Validate administration location meets length requirements
        (asserts! (validate-standard-text-field administration-location-name) ERR-INVALID-FACILITY)
        
        (match (map-get? vaccine-batch-registry {batch-identifier: source-batch-identifier})
            batch-metadata (begin
                ;; Ensure batch has remaining doses available for administration
                (asserts! (> (get remaining-dose-count batch-metadata) u0) ERR-INSUFFICIENT-DOSES)
                ;; Ensure batch operational status permits administration
                (asserts! (is-eq (get operational-status batch-metadata) "active") ERR-INVALID-BATCH-DATA)
                ;; Ensure batch has not exceeded expiration date
                (asserts! (<= blockchain-current-height (get expiration-timestamp batch-metadata)) ERR-BATCH-EXPIRED)
                
                ;; Decrement available dose count in batch inventory
                (map-set vaccine-batch-registry
                    {batch-identifier: source-batch-identifier}
                    (merge batch-metadata {remaining-dose-count: (- (get remaining-dose-count batch-metadata) u1)}))
                
                ;; Update patient immunization record with new vaccination event
                (match (map-get? patient-immunization-registry {patient-unique-identifier: patient-unique-identifier})
                    existing-patient-record (begin
                        ;; Ensure patient has not exceeded maximum allowed doses
                        (asserts! (< (get cumulative-dose-count existing-patient-record) patient-dose-limit)
                                ERR-MAX-DOSES-EXCEEDED)
                        
                        (let ((upcoming-dose-number (+ (get cumulative-dose-count existing-patient-record) u1)))
                            ;; Enforce minimum interval between doses for subsequent vaccinations
                            (if (> upcoming-dose-number u1)
                                (asserts! (>= (- blockchain-current-height
                                    (get administration-timestamp (unwrap-panic (element-at
                                        (get vaccination-event-history existing-patient-record)
                                        (- upcoming-dose-number u2)))))
                                    minimum-days-between-doses)
                                    ERR-DOSE-INTERVAL-VIOLATION)
                                true
                            )
                            
                            ;; Append new vaccination event to patient history
                            (ok (map-set patient-immunization-registry
                                {patient-unique-identifier: patient-unique-identifier}
                                {
                                    vaccination-event-history: (unwrap-panic (as-max-len?
                                        (append (get vaccination-event-history existing-patient-record)
                                            {
                                                source-batch-identifier: source-batch-identifier,
                                                administration-timestamp: blockchain-current-height,
                                                vaccine-product-name: (get vaccine-product-name batch-metadata),
                                                dose-number-in-series: upcoming-dose-number,
                                                administering-provider: tx-sender,
                                                administration-facility: administration-location-name,
                                                next-dose-scheduled-timestamp: (some (+ blockchain-current-height minimum-days-between-doses))
                                            }
                                        ) u10)),
                                    cumulative-dose-count: upcoming-dose-number,
                                    adverse-reaction-reports: (get adverse-reaction-reports existing-patient-record),
                                    medical-exemption-justification: (get medical-exemption-justification existing-patient-record)
                                }))))
                    ;; Initialize new patient record for first-time vaccination
                    (ok (map-set patient-immunization-registry
                        {patient-unique-identifier: patient-unique-identifier}
                        {
                            vaccination-event-history: (list
                                {
                                    source-batch-identifier: source-batch-identifier,
                                    administration-timestamp: blockchain-current-height,
                                    vaccine-product-name: (get vaccine-product-name batch-metadata),
                                    dose-number-in-series: u1,
                                    administering-provider: tx-sender,
                                    administration-facility: administration-location-name,
                                    next-dose-scheduled-timestamp: (some (+ blockchain-current-height minimum-days-between-doses))
                                }),
                            cumulative-dose-count: u1,
                            adverse-reaction-reports: (list),
                            medical-exemption-justification: none
                        })))
            )
            ERR-BATCH-NOT-FOUND
        )
    )
)