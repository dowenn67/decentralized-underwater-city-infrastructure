;; Marine Ecosystem Integrator Contract
;; Integrates underwater habitats with marine ecosystems, monitors environmental impact,
;; manages biodiversity, and ensures sustainable coexistence with marine life

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-insufficient-funds (err u203))
(define-constant err-invalid-parameters (err u204))
(define-constant err-ecosystem-critical (err u205))
(define-constant err-species-protected (err u206))
(define-constant err-pollution-limit-exceeded (err u207))
(define-constant err-unauthorized-zone (err u208))
(define-constant err-migration-route-blocked (err u209))

;; Environmental thresholds
(define-constant max-pollution-level u50) ;; parts per million
(define-constant min-biodiversity-index u75) ;; percentage
(define-constant max-noise-level u120) ;; decibels
(define-constant min-coral-coverage u60) ;; percentage
(define-constant max-temperature-change u300) ;; 3C in hundredths
(define-constant min-ph-level u780) ;; pH 7.8 * 100
(define-constant max-ph-level u820) ;; pH 8.2 * 100
(define-constant monitoring-fee u500000) ;; microSTX

;; Data Variables
(define-data-var total-zones uint u0)
(define-data-var total-species-monitored uint u0)
(define-data-var ecosystem-health-score uint u100)
(define-data-var alert-mode bool false)
(define-data-var carbon-offset-credits uint u0)
(define-data-var research-contributions uint u0)

;; Data Maps

;; Marine zones with comprehensive monitoring
(define-map marine-zones
  { zone-id: uint }
  {
    coordinator: principal,
    location: { center-lat: int, center-lon: int, radius: uint },
    depth-range: { min-depth: uint, max-depth: uint },
    zone-type: (string-ascii 25), ;; coral-reef, deep-sea, coastal, open-ocean
    habitat-integration: {
      connected-habitats: (list 10 uint),
      integration-level: uint, ;; 1-5 scale
      last-assessment: uint
    },
    environmental-data: {
      temperature: int, ;; celsius * 100
      salinity: uint, ;; parts per thousand
      ph-level: uint, ;; pH * 100
      dissolved-oxygen: uint, ;; mg/L
      pollution-level: uint, ;; ppm
      noise-level: uint ;; decibels
    },
    biodiversity: {
      species-count: uint,
      biodiversity-index: uint, ;; percentage
      endangered-species: uint,
      coral-coverage: uint, ;; percentage for reef zones
      biomass-density: uint ;; kg per cubic meter
    },
    protection-status: (string-ascii 20), ;; protected, monitored, restricted, open
    created-at: uint,
    last-updated: uint
  }
)

;; Marine species tracking and protection
(define-map marine-species
  { species-id: uint }
  {
    scientific-name: (string-ascii 50),
    common-name: (string-ascii 30),
    conservation-status: (string-ascii 15), ;; critical, endangered, vulnerable, stable
    habitat-zones: (list 20 uint),
    population-estimate: uint,
    migration-pattern: {
      seasonal: bool,
      migration-zones: (list 10 uint),
      breeding-season: { start-month: uint, end-month: uint }
    },
    threats: {
      habitat-loss: bool,
      pollution: bool,
      climate-change: bool,
      human-activity: bool
    },
    monitoring-frequency: uint, ;; days
    last-sighting: uint,
    researcher: (optional principal)
  }
)

;; Environmental monitoring stations
(define-map monitoring-stations
  { station-id: uint }
  {
    zone-id: uint,
    operator: principal,
    station-type: (string-ascii 20), ;; autonomous, manned, hybrid
    sensors: {
      temperature: bool,
      ph-meter: bool,
      oxygen-sensor: bool,
      pollution-detector: bool,
      acoustic-monitor: bool,
      camera-system: bool
    },
    data-collection: {
      frequency: uint, ;; hours
      last-reading: uint,
      data-quality: uint, ;; percentage
      transmission-status: (string-ascii 15)
    },
    maintenance: {
      last-service: uint,
      next-scheduled: uint,
      operational-status: (string-ascii 15)
    },
    power-source: (string-ascii 20),
    deployment-date: uint
  }
)

;; Conservation initiatives and projects
(define-map conservation-projects
  { project-id: uint }
  {
    project-name: (string-ascii 50),
    lead-researcher: principal,
    target-zones: (list 5 uint),
    project-type: (string-ascii 25), ;; restoration, protection, research, education
    objectives: (list 5 (string-ascii 100)),
    funding: {
      required: uint,
      raised: uint,
      contributors: (list 20 principal)
    },
    timeline: {
      start-date: uint,
      end-date: uint,
      milestones: (list 10 uint)
    },
    impact-metrics: {
      species-protected: uint,
      area-restored: uint, ;; square meters
      pollution-reduced: uint, ;; percentage
      community-engagement: uint
    },
    status: (string-ascii 20), ;; planning, active, completed, suspended
    last-updated: uint
  }
)

;; Pollution and disturbance incidents
(define-map environmental-incidents
  { incident-id: uint }
  {
    zone-id: uint,
    incident-type: (string-ascii 25), ;; pollution, noise, thermal, chemical
    severity: uint, ;; 1-5 scale
    source: (string-ascii 30),
    affected-area: uint, ;; square meters
    species-impact: {
      affected-species: (list 10 uint),
      mortality-estimate: uint,
      displacement-count: uint
    },
    response-actions: (list 10 (string-ascii 100)),
    cleanup-cost: uint,
    responsible-party: (optional principal),
    reported-by: principal,
    incident-date: uint,
    resolved: bool,
    resolution-date: (optional uint)
  }
)

;; Research data and findings
(define-map research-data
  { data-id: uint }
  {
    researcher: principal,
    zone-id: uint,
    research-type: (string-ascii 25), ;; behavioral, population, environmental
    data-category: (string-ascii 20),
    findings: (string-ascii 200),
    significance: uint, ;; 1-5 scale
    peer-reviewed: bool,
    publication-date: uint,
    access-level: (string-ascii 15), ;; public, restricted, private
    citations: uint,
    collaboration-credits: uint
  }
)

;; Global counters
(define-data-var next-zone-id uint u1)
(define-data-var next-species-id uint u1)
(define-data-var next-station-id uint u1)
(define-data-var next-project-id uint u1)
(define-data-var next-incident-id uint u1)
(define-data-var next-data-id uint u1)

;; Authorization helpers
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-zone-coordinator (zone-id uint))
  (match (map-get? marine-zones { zone-id: zone-id })
    zone-data (is-eq tx-sender (get coordinator zone-data))
    false
  )
)

(define-private (is-authorized-researcher (zone-id uint))
  (or (is-zone-coordinator zone-id) (is-owner))
)

;; Environmental validation helpers
(define-private (is-safe-pollution-level (level uint))
  (<= level max-pollution-level)
)

(define-private (is-adequate-biodiversity (index uint))
  (>= index min-biodiversity-index)
)

(define-private (is-acceptable-noise-level (level uint))
  (<= level max-noise-level)
)

(define-private (calculate-ecosystem-impact-score 
  (pollution uint) 
  (biodiversity uint) 
  (noise uint)
  (temperature-change int)
  (ph uint)
  )
  (let (
    (pollution-score (if (is-safe-pollution-level pollution) u25 u0))
    (biodiversity-score (if (is-adequate-biodiversity biodiversity) u25 u0))
    (noise-score (if (is-acceptable-noise-level noise) u25 u0))
    (ph-score (if (and (>= ph min-ph-level) (<= ph max-ph-level)) u25 u0))
  )
    (+ pollution-score biodiversity-score noise-score ph-score)
  )
)

;; Public Functions

;; Register a new marine monitoring zone
(define-public (register-marine-zone
  (center-lat int)
  (center-lon int)
  (radius uint)
  (min-depth uint)
  (max-depth uint)
  (zone-type (string-ascii 25))
  )
  (let (
    (zone-id (var-get next-zone-id))
  )
    (asserts! (> radius u0) err-invalid-parameters)
    (asserts! (< min-depth max-depth) err-invalid-parameters)
    (asserts! (>= (stx-get-balance tx-sender) monitoring-fee) err-insufficient-funds)
    
    (try! (stx-transfer? monitoring-fee tx-sender contract-owner))
    
    (map-set marine-zones
      { zone-id: zone-id }
      {
        coordinator: tx-sender,
        location: { center-lat: center-lat, center-lon: center-lon, radius: radius },
        depth-range: { min-depth: min-depth, max-depth: max-depth },
        zone-type: zone-type,
        habitat-integration: {
          connected-habitats: (list),
          integration-level: u1,
          last-assessment: block-height
        },
        environmental-data: {
          temperature: 1500, ;; 15C default
          salinity: u35,
          ph-level: u800, ;; pH 8.0
          dissolved-oxygen: u8,
          pollution-level: u0,
          noise-level: u40
        },
        biodiversity: {
          species-count: u0,
          biodiversity-index: u100,
          endangered-species: u0,
          coral-coverage: u0,
          biomass-density: u50
        },
        protection-status: "monitored",
        created-at: block-height,
        last-updated: block-height
      }
    )
    
    (var-set next-zone-id (+ zone-id u1))
    (var-set total-zones (+ (var-get total-zones) u1))
    
    (ok zone-id)
  )
)

;; Register a marine species for monitoring
(define-public (register-species
  (scientific-name (string-ascii 50))
  (common-name (string-ascii 30))
  (conservation-status (string-ascii 15))
  (population-estimate uint)
  (habitat-zones (list 20 uint))
  )
  (let (
    (species-id (var-get next-species-id))
  )
    (asserts! (> population-estimate u0) err-invalid-parameters)
    
    (map-set marine-species
      { species-id: species-id }
      {
        scientific-name: scientific-name,
        common-name: common-name,
        conservation-status: conservation-status,
        habitat-zones: habitat-zones,
        population-estimate: population-estimate,
        migration-pattern: {
          seasonal: false,
          migration-zones: (list),
          breeding-season: { start-month: u1, end-month: u12 }
        },
        threats: {
          habitat-loss: false,
          pollution: false,
          climate-change: false,
          human-activity: false
        },
        monitoring-frequency: u30, ;; monthly
        last-sighting: block-height,
        researcher: (some tx-sender)
      }
    )
    
    (var-set next-species-id (+ species-id u1))
    (var-set total-species-monitored (+ (var-get total-species-monitored) u1))
    
    (ok species-id)
  )
)

;; Update environmental data for a zone
(define-public (update-environmental-data
  (zone-id uint)
  (temperature int)
  (salinity uint)
  (ph-level uint)
  (dissolved-oxygen uint)
  (pollution-level uint)
  (noise-level uint)
  )
  (let (
    (zone-data (unwrap! (map-get? marine-zones { zone-id: zone-id }) err-not-found))
  )
    (asserts! (is-authorized-researcher zone-id) err-owner-only)
    
    ;; Check for critical environmental conditions
    (if (or 
        (not (is-safe-pollution-level pollution-level))
        (not (is-acceptable-noise-level noise-level))
        (< ph-level min-ph-level)
        (> ph-level max-ph-level)
      )
      (begin
        (var-set alert-mode true)
        (try! (report-environmental-incident 
               zone-id 
               "environmental-threshold" 
               u3 
               "monitoring-system" 
               u1000))
        err-ecosystem-critical
      )
      (begin
        (map-set marine-zones
          { zone-id: zone-id }
          (merge zone-data {
            environmental-data: {
              temperature: temperature,
              salinity: salinity,
              ph-level: ph-level,
              dissolved-oxygen: dissolved-oxygen,
              pollution-level: pollution-level,
              noise-level: noise-level
            },
            last-updated: block-height
          })
        )
        (ok true)
      )
    )
  )
)

;; Update biodiversity data for a zone
(define-public (update-biodiversity-data
  (zone-id uint)
  (species-count uint)
  (biodiversity-index uint)
  (endangered-species uint)
  (coral-coverage uint)
  (biomass-density uint)
  )
  (let (
    (zone-data (unwrap! (map-get? marine-zones { zone-id: zone-id }) err-not-found))
  )
    (asserts! (is-authorized-researcher zone-id) err-owner-only)
    
    ;; Check biodiversity thresholds
    (if (or 
        (not (is-adequate-biodiversity biodiversity-index))
        (> endangered-species (/ species-count u2)) ;; More than half endangered
      )
      (begin
        (var-set alert-mode true)
        err-ecosystem-critical
      )
      (begin
        (map-set marine-zones
          { zone-id: zone-id }
          (merge zone-data {
            biodiversity: {
              species-count: species-count,
              biodiversity-index: biodiversity-index,
              endangered-species: endangered-species,
              coral-coverage: coral-coverage,
              biomass-density: biomass-density
            },
            last-updated: block-height
          })
        )
        (ok true)
      )
    )
  )
)

;; Deploy monitoring station
(define-public (deploy-monitoring-station
  (zone-id uint)
  (station-type (string-ascii 20))
  (power-source (string-ascii 20))
  (monitoring-frequency uint)
  )
  (let (
    (station-id (var-get next-station-id))
  )
    (asserts! (is-authorized-researcher zone-id) err-owner-only)
    (asserts! (is-some (map-get? marine-zones { zone-id: zone-id })) err-not-found)
    (asserts! (> monitoring-frequency u0) err-invalid-parameters)
    
    (map-set monitoring-stations
      { station-id: station-id }
      {
        zone-id: zone-id,
        operator: tx-sender,
        station-type: station-type,
        sensors: {
          temperature: true,
          ph-meter: true,
          oxygen-sensor: true,
          pollution-detector: true,
          acoustic-monitor: true,
          camera-system: false
        },
        data-collection: {
          frequency: monitoring-frequency,
          last-reading: block-height,
          data-quality: u95,
          transmission-status: "active"
        },
        maintenance: {
          last-service: block-height,
          next-scheduled: (+ block-height u4320), ;; ~30 days
          operational-status: "operational"
        },
        power-source: power-source,
        deployment-date: block-height
      }
    )
    
    (var-set next-station-id (+ station-id u1))
    (ok station-id)
  )
)

;; Report environmental incident
(define-public (report-environmental-incident
  (zone-id uint)
  (incident-type (string-ascii 25))
  (severity uint)
  (source (string-ascii 30))
  (affected-area uint)
  )
  (let (
    (incident-id (var-get next-incident-id))
  )
    (asserts! (is-some (map-get? marine-zones { zone-id: zone-id })) err-not-found)
    (asserts! (<= severity u5) err-invalid-parameters)
    
    (map-set environmental-incidents
      { incident-id: incident-id }
      {
        zone-id: zone-id,
        incident-type: incident-type,
        severity: severity,
        source: source,
        affected-area: affected-area,
        species-impact: {
          affected-species: (list),
          mortality-estimate: u0,
          displacement-count: u0
        },
        response-actions: (list),
        cleanup-cost: u0,
        responsible-party: none,
        reported-by: tx-sender,
        incident-date: block-height,
        resolved: false,
        resolution-date: none
      }
    )
    
    (var-set next-incident-id (+ incident-id u1))
    (if (>= severity u4) (var-set alert-mode true) true)
    (ok incident-id)
  )
)

;; Create conservation project
(define-public (create-conservation-project
  (project-name (string-ascii 50))
  (target-zones (list 5 uint))
  (project-type (string-ascii 25))
  (required-funding uint)
  )
  (let (
    (project-id (var-get next-project-id))
  )
    (asserts! (> required-funding u0) err-invalid-parameters)
    
    (map-set conservation-projects
      { project-id: project-id }
      {
        project-name: project-name,
        lead-researcher: tx-sender,
        target-zones: target-zones,
        project-type: project-type,
        objectives: (list),
        funding: {
          required: required-funding,
          raised: u0,
          contributors: (list)
        },
        timeline: {
          start-date: block-height,
          end-date: (+ block-height u52560), ;; ~1 year
          milestones: (list)
        },
        impact-metrics: {
          species-protected: u0,
          area-restored: u0,
          pollution-reduced: u0,
          community-engagement: u0
        },
        status: "planning",
        last-updated: block-height
      }
    )
    
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

;; Submit research data
(define-public (submit-research-data
  (zone-id uint)
  (research-type (string-ascii 25))
  (data-category (string-ascii 20))
  (findings (string-ascii 200))
  (significance uint)
  )
  (let (
    (data-id (var-get next-data-id))
  )
    (asserts! (is-some (map-get? marine-zones { zone-id: zone-id })) err-not-found)
    (asserts! (<= significance u5) err-invalid-parameters)
    
    (map-set research-data
      { data-id: data-id }
      {
        researcher: tx-sender,
        zone-id: zone-id,
        research-type: research-type,
        data-category: data-category,
        findings: findings,
        significance: significance,
        peer-reviewed: false,
        publication-date: block-height,
        access-level: "public",
        citations: u0,
        collaboration-credits: u1
      }
    )
    
    (var-set next-data-id (+ data-id u1))
    (var-set research-contributions (+ (var-get research-contributions) u1))
    
    (ok data-id)
  )
)

;; Read-only functions

(define-read-only (get-marine-zone (zone-id uint))
  (map-get? marine-zones { zone-id: zone-id })
)

(define-read-only (get-species (species-id uint))
  (map-get? marine-species { species-id: species-id })
)

(define-read-only (get-monitoring-station (station-id uint))
  (map-get? monitoring-stations { station-id: station-id })
)

(define-read-only (get-conservation-project (project-id uint))
  (map-get? conservation-projects { project-id: project-id })
)

(define-read-only (get-environmental-incident (incident-id uint))
  (map-get? environmental-incidents { incident-id: incident-id })
)

(define-read-only (get-research-data (data-id uint))
  (map-get? research-data { data-id: data-id })
)

(define-read-only (get-total-zones)
  (var-get total-zones)
)

(define-read-only (get-total-species-monitored)
  (var-get total-species-monitored)
)

(define-read-only (get-ecosystem-health-score)
  (var-get ecosystem-health-score)
)

(define-read-only (is-alert-mode)
  (var-get alert-mode)
)

(define-read-only (get-carbon-offset-credits)
  (var-get carbon-offset-credits)
)

(define-read-only (get-research-contributions)
  (var-get research-contributions)
)

(define-read-only (calculate-zone-environmental-score (zone-id uint))
  (match (map-get? marine-zones { zone-id: zone-id })
    zone-data
    (let (
      (env-data (get environmental-data zone-data))
      (bio-data (get biodiversity zone-data))
    )
      (some (calculate-ecosystem-impact-score
        (get pollution-level env-data)
        (get biodiversity-index bio-data)
        (get noise-level env-data)
        (get temperature env-data)
        (get ph-level env-data)
      ))
    )
    none
  )
)

