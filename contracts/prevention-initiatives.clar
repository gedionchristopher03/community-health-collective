;; Community Health Collective - Prevention Initiatives Contract
;; Organize preventive health initiatives and screenings

(define-data-var initiative-counter uint u0)
(define-data-var admin principal tx-sender)

(define-constant ERR-UNAUTHORIZED (err u1200))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u1201))
(define-constant ERR-INVALID-STATUS (err u1202))

(define-constant STATUS-PLANNED u1)
(define-constant STATUS-ACTIVE u2)
(define-constant STATUS-COMPLETED u3)

(define-map prevention-initiatives uint {
    id: uint,
    name: (string-ascii 100),
    initiative-type: (string-ascii 50),
    target-population: (string-ascii 100),
    organizer: principal,
    start-date: uint,
    end-date: uint,
    status: uint,
    participants-served: uint,
    health-impact-score: uint,
    cost-effectiveness: uint
})

(define-map screening-programs uint {
    program-id: uint,
    screening-type: (string-ascii 50),
    location: (string-ascii 100),
    capacity: uint,
    scheduled-date: uint,
    participants-screened: uint,
    abnormal-results: uint,
    referrals-made: uint
})

(define-map health-alerts (string-ascii 50) {
    alert-type: (string-ascii 50),
    severity-level: uint,
    affected-area: (string-ascii 100),
    alert-message: (string-ascii 300),
    issued-date: uint,
    expiry-date: uint,
    active: bool
})

(define-public (create-prevention-initiative (name (string-ascii 100)) (initiative-type (string-ascii 50)) (target-population (string-ascii 100)) (start-date uint) (end-date uint))
    (let (
        (initiative-id (+ (var-get initiative-counter) u1))
    )
        (map-set prevention-initiatives initiative-id {
            id: initiative-id,
            name: name,
            initiative-type: initiative-type,
            target-population: target-population,
            organizer: tx-sender,
            start-date: start-date,
            end-date: end-date,
            status: STATUS-PLANNED,
            participants-served: u0,
            health-impact-score: u0,
            cost-effectiveness: u0
        })
        (var-set initiative-counter initiative-id)
        (ok initiative-id)
    )
)

(define-public (schedule-screening (screening-type (string-ascii 50)) (location (string-ascii 100)) (capacity uint) (scheduled-date uint))
    (let (
        (program-id (+ (var-get initiative-counter) u1))
    )
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set screening-programs program-id {
            program-id: program-id,
            screening-type: screening-type,
            location: location,
            capacity: capacity,
            scheduled-date: scheduled-date,
            participants-screened: u0,
            abnormal-results: u0,
            referrals-made: u0
        })
        (ok program-id)
    )
)

(define-public (issue-health-alert (alert-type (string-ascii 50)) (severity-level uint) (affected-area (string-ascii 100)) (alert-message (string-ascii 300)) (expiry-date uint))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set health-alerts alert-type {
            alert-type: alert-type,
            severity-level: severity-level,
            affected-area: affected-area,
            alert-message: alert-message,
            issued-date: stacks-block-height,
            expiry-date: expiry-date,
            active: true
        })
        (ok true)
    )
)

(define-public (update-screening-results (program-id uint) (participants-screened uint) (abnormal-results uint) (referrals-made uint))
    (let (
        (program (unwrap! (map-get? screening-programs program-id) ERR-INITIATIVE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set screening-programs program-id (merge program {
            participants-screened: participants-screened,
            abnormal-results: abnormal-results,
            referrals-made: referrals-made
        }))
        (ok true)
    )
)

(define-read-only (get-prevention-initiative (initiative-id uint))
    (map-get? prevention-initiatives initiative-id)
)

(define-read-only (get-screening-program (program-id uint))
    (map-get? screening-programs program-id)
)

(define-read-only (get-health-alert (alert-type (string-ascii 50)))
    (map-get? health-alerts alert-type)
)

(define-read-only (get-initiative-count)
    (var-get initiative-counter)
)
