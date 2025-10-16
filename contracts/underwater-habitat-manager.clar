;; Underwater Habitat Manager Contract
;; Manages underwater habitat infrastructure including pressure systems, 
;; life support, structural integrity, and resident management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-parameters (err u104))
(define-constant err-habitat-not-active (err u105))
(define-constant err-capacity-exceeded (err u106))
(define-constant err-maintenance-required (err u107))
(define-constant err-emergency-protocol (err u108))

;; System limits
(define-constant max-depth u10000) ;; meters
(define-constant max-pressure u1000) ;; atmospheres
(define-constant max-capacity u500) ;; residents per habitat
(define-constant min-oxygen-level u18) ;; percentage
(define-constant max-co2-level u5) ;; percentage
(define-constant habitat-registration-fee u1000000) ;; microSTX

;; Data Variables
(define-data-var total-habitats uint u0)
(define-data-var total-residents uint u0)
(define-data-var emergency-mode bool false)
(define-data-var system-version uint u1)
(define-data-var maintenance-fund uint u0)

;; Data Maps

;; Habitat registry with comprehensive data
(define-map habitats 
  { habitat-id: uint }
  {
    owner: principal,
    location: { depth: uint, latitude: int, longitude: int },
    capacity: uint,
    current-residents: uint,
    status: (string-ascii 20), ;; active, maintenance, emergency, inactive
    life-support: {
      oxygen-level: uint,
      co2-level: uint,
      temperature: int, ;; celsius * 100
      humidity: uint,
      pressure: uint
    },
    structural: {
      integrity: uint, ;; percentage
      hull-thickness: uint, ;; millimeters
      last-inspection: uint, ;; block height
      material-type: (string-ascii 30)
    },
    energy: {
      power-source: (string-ascii 20),
      consumption: uint, ;; watts
      backup-available: bool,
      efficiency-rating: uint
    },
    created-at: uint,
    last-updated: uint
  }
)

;; Resident management
(define-map residents
  { resident-id: principal }
  {
    habitat-id: uint,
    role: (string-ascii 20), ;; scientist, engineer, medic, security, civilian
    clearance-level: uint, ;; 1-5
    entry-date: uint,
    medical-status: (string-ascii 15), ;; healthy, monitoring, critical
    emergency-contact: principal
  }
)

;; Maintenance schedules
(define-map maintenance-schedule
  { schedule-id: uint }
  {
    habitat-id: uint,
    maintenance-type: (string-ascii 30),
    scheduled-block: uint,
    estimated-duration: uint, ;; blocks
    priority: uint, ;; 1-5 (5 is critical)
    assigned-tech: (optional principal),
    status: (string-ascii 15), ;; scheduled, in-progress, completed, cancelled
    cost-estimate: uint
  }
)

;; Emergency protocols
(define-map emergency-protocols
  { protocol-id: uint }
  {
    habitat-id: uint,
    protocol-type: (string-ascii 25), ;; evacuation, lockdown, medical, structural
    trigger-condition: (string-ascii 50),
    response-steps: (list 10 (string-ascii 100)),
    priority-level: uint,
    auto-execute: bool,
    last-triggered: (optional uint)
  }
)

;; Resource tracking
(define-map resources
  { habitat-id: uint, resource-type: (string-ascii 20) }
  {
    current-level: uint,
    capacity: uint,
    consumption-rate: uint,
    last-resupply: uint,
    critical-threshold: uint,
    supplier: (optional principal)
  }
)

;; Global counters
(define-data-var next-habitat-id uint u1)
(define-data-var next-schedule-id uint u1)
(define-data-var next-protocol-id uint u1)

;; Authorization helpers
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-habitat-owner (habitat-id uint))
  (match (map-get? habitats { habitat-id: habitat-id })
    habitat-data (is-eq tx-sender (get owner habitat-data))
    false
  )
)

;; Validation helpers
(define-private (is-valid-depth (depth uint))
  (and (> depth u0) (<= depth max-depth))
)

(define-private (is-valid-pressure (pressure uint))
  (and (> pressure u0) (<= pressure max-pressure))
)

(define-private (is-valid-capacity (capacity uint))
  (and (> capacity u0) (<= capacity max-capacity))
)

(define-private (calculate-pressure-for-depth (depth uint))
  (+ u1 (/ depth u10))
)

;; Public Functions

;; Register a new underwater habitat
(define-public (register-habitat 
  (depth uint) 
  (latitude int) 
  (longitude int) 
  (capacity uint)
  (material-type (string-ascii 30))
  (power-source (string-ascii 20))
  )
  (let (
    (habitat-id (var-get next-habitat-id))
    (calculated-pressure (calculate-pressure-for-depth depth))
  )
    (asserts! (is-valid-depth depth) err-invalid-parameters)
    (asserts! (is-valid-capacity capacity) err-invalid-parameters)
    (asserts! (>= (stx-get-balance tx-sender) habitat-registration-fee) err-insufficient-funds)
    
    (try! (stx-transfer? habitat-registration-fee tx-sender contract-owner))
    
    (map-set habitats
      { habitat-id: habitat-id }
      {
        owner: tx-sender,
        location: { depth: depth, latitude: latitude, longitude: longitude },
        capacity: capacity,
        current-residents: u0,
        status: "inactive",
        life-support: {
          oxygen-level: u21,
          co2-level: u0,
          temperature: 2000, ;; 20C
          humidity: u45,
          pressure: calculated-pressure
        },
        structural: {
          integrity: u100,
          hull-thickness: u500, ;; 500mm default
          last-inspection: block-height,
          material-type: material-type
        },
        energy: {
          power-source: power-source,
          consumption: u5000, ;; 5kW default
          backup-available: false,
          efficiency-rating: u75
        },
        created-at: block-height,
        last-updated: block-height
      }
    )
    
    (var-set next-habitat-id (+ habitat-id u1))
    (var-set total-habitats (+ (var-get total-habitats) u1))
    
    (ok habitat-id)
  )
)

;; Activate a habitat for occupancy
(define-public (activate-habitat (habitat-id uint))
  (let (
    (habitat-data (unwrap! (map-get? habitats { habitat-id: habitat-id }) err-not-found))
  )
    (asserts! (is-habitat-owner habitat-id) err-owner-only)
    (asserts! (is-eq (get status habitat-data) "inactive") err-invalid-parameters)
    
    ;; Check safety parameters
    (asserts! (>= (get oxygen-level (get life-support habitat-data)) min-oxygen-level) err-invalid-parameters)
    (asserts! (<= (get co2-level (get life-support habitat-data)) max-co2-level) err-invalid-parameters)
    (asserts! (>= (get integrity (get structural habitat-data)) u90) err-invalid-parameters)
    
    (map-set habitats
      { habitat-id: habitat-id }
      (merge habitat-data { status: "active", last-updated: block-height })
    )
    
    (ok true)
  )
)

;; Register a resident to a habitat
(define-public (register-resident 
  (habitat-id uint)
  (resident principal)
  (role (string-ascii 20))
  (clearance-level uint)
  (emergency-contact principal)
  )
  (let (
    (habitat-data (unwrap! (map-get? habitats { habitat-id: habitat-id }) err-not-found))
  )
    (asserts! (is-habitat-owner habitat-id) err-owner-only)
    (asserts! (is-eq (get status habitat-data) "active") err-habitat-not-active)
    (asserts! (< (get current-residents habitat-data) (get capacity habitat-data)) err-capacity-exceeded)
    (asserts! (<= clearance-level u5) err-invalid-parameters)
    (asserts! (is-none (map-get? residents { resident-id: resident })) err-already-exists)
    
    (map-set residents
      { resident-id: resident }
      {
        habitat-id: habitat-id,
        role: role,
        clearance-level: clearance-level,
        entry-date: block-height,
        medical-status: "healthy",
        emergency-contact: emergency-contact
      }
    )
    
    (map-set habitats
      { habitat-id: habitat-id }
      (merge habitat-data {
        current-residents: (+ (get current-residents habitat-data) u1),
        last-updated: block-height
      })
    )
    
    (var-set total-residents (+ (var-get total-residents) u1))
    (ok true)
  )
)

;; Update life support systems
(define-public (update-life-support 
  (habitat-id uint)
  (oxygen-level uint)
  (co2-level uint)
  (temperature int)
  (humidity uint)
  )
  (let (
    (habitat-data (unwrap! (map-get? habitats { habitat-id: habitat-id }) err-not-found))
  )
    (asserts! (is-habitat-owner habitat-id) err-owner-only)
    
    ;; Check for critical conditions
    (if (or (< oxygen-level min-oxygen-level) (> co2-level max-co2-level))
      (begin
        (try! (trigger-emergency habitat-id "life-support-critical"))
        err-emergency-protocol
      )
      (begin
        (map-set habitats
          { habitat-id: habitat-id }
          (merge habitat-data {
            life-support: (merge (get life-support habitat-data) {
              oxygen-level: oxygen-level,
              co2-level: co2-level,
              temperature: temperature,
              humidity: humidity
            }),
            last-updated: block-height
          })
        )
        (ok true)
      )
    )
  )
)

;; Schedule maintenance
(define-public (schedule-maintenance 
  (habitat-id uint)
  (maintenance-type (string-ascii 30))
  (scheduled-block uint)
  (duration uint)
  (priority uint)
  (cost-estimate uint)
  )
  (let (
    (schedule-id (var-get next-schedule-id))
  )
    (asserts! (is-habitat-owner habitat-id) err-owner-only)
    (asserts! (> scheduled-block block-height) err-invalid-parameters)
    (asserts! (<= priority u5) err-invalid-parameters)
    (asserts! (is-some (map-get? habitats { habitat-id: habitat-id })) err-not-found)
    
    (map-set maintenance-schedule
      { schedule-id: schedule-id }
      {
        habitat-id: habitat-id,
        maintenance-type: maintenance-type,
        scheduled-block: scheduled-block,
        estimated-duration: duration,
        priority: priority,
        assigned-tech: none,
        status: "scheduled",
        cost-estimate: cost-estimate
      }
    )
    
    (var-set next-schedule-id (+ schedule-id u1))
    (ok schedule-id)
  )
)

;; Emergency protocol trigger
(define-public (trigger-emergency (habitat-id uint) (emergency-type (string-ascii 25)))
  (let (
    (habitat-data (unwrap! (map-get? habitats { habitat-id: habitat-id }) err-not-found))
  )
    (asserts! (is-habitat-owner habitat-id) err-owner-only)
    
    (map-set habitats
      { habitat-id: habitat-id }
      (merge habitat-data { status: "emergency", last-updated: block-height })
    )
    
    (var-set emergency-mode true)
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-habitat (habitat-id uint))
  (map-get? habitats { habitat-id: habitat-id })
)

(define-read-only (get-resident (resident-id principal))
  (map-get? residents { resident-id: resident-id })
)

(define-read-only (get-maintenance-schedule (schedule-id uint))
  (map-get? maintenance-schedule { schedule-id: schedule-id })
)

(define-read-only (get-total-habitats)
  (var-get total-habitats)
)

(define-read-only (get-total-residents)
  (var-get total-residents)
)

(define-read-only (is-emergency-mode)
  (var-get emergency-mode)
)

(define-read-only (get-system-version)
  (var-get system-version)
)

(define-read-only (calculate-habitat-safety-score (habitat-id uint))
  (match (map-get? habitats { habitat-id: habitat-id })
    habitat-data
    (let (
      (life-support-score (+ 
        (if (>= (get oxygen-level (get life-support habitat-data)) min-oxygen-level) u25 u0)
        (if (<= (get co2-level (get life-support habitat-data)) max-co2-level) u25 u0)
      ))
      (structural-score (/ (get integrity (get structural habitat-data)) u2))
      (capacity-score (if (<= (get current-residents habitat-data) (get capacity habitat-data)) u25 u0))
    )
      (some (+ life-support-score structural-score capacity-score))
    )
    none
  )
)

