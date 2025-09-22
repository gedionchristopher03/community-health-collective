;; Community Health Collective - Wellness Programs Contract
;; Coordinate community wellness programs and health education

(define-data-var program-counter uint u0)
(define-data-var admin principal tx-sender)

(define-constant ERR-UNAUTHORIZED (err u1000))
(define-constant ERR-PROGRAM-NOT-FOUND (err u1001))
(define-constant ERR-INVALID-STATUS (err u1002))
(define-constant ERR-ALREADY-ENROLLED (err u1003))
(define-constant ERR-PROGRAM-FULL (err u1004))

(define-constant STATUS-PLANNED u1)
(define-constant STATUS-ACTIVE u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

(define-map wellness-programs uint {
    id: uint,
    name: (string-ascii 100),
    description: (string-ascii 300),
    program-type: (string-ascii 50),
    coordinator: principal,
    max-participants: uint,
    current-participants: uint,
    start-date: uint,
    end-date: uint,
    status: uint,
    resources-allocated: uint,
    completion-rate: uint,
    health-outcomes: uint
})

(define-map program-enrollment {program-id: uint, participant: principal} {
    enrolled-date: uint,
    participation-score: uint,
    health-improvement: uint,
    completed: bool
})

(define-map wellness-coaches principal {
    name: (string-ascii 100),
    specialization: (string-ascii 100),
    certification-level: uint,
    programs-managed: uint,
    participant-satisfaction: uint,
    active: bool
})

(define-map health-education-resources (string-ascii 50) {
    resource-name: (string-ascii 50),
    content-type: (string-ascii 30),
    target-audience: (string-ascii 100),
    access-count: uint,
    effectiveness-rating: uint
})

(define-public (create-wellness-program (name (string-ascii 100)) (description (string-ascii 300)) (program-type (string-ascii 50))
                                       (max-participants uint) (start-date uint) (end-date uint) (resources-allocated uint))
    (let (
        (program-id (+ (var-get program-counter) u1))
    )
        (map-set wellness-programs program-id {
            id: program-id,
            name: name,
            description: description,
            program-type: program-type,
            coordinator: tx-sender,
            max-participants: max-participants,
            current-participants: u0,
            start-date: start-date,
            end-date: end-date,
            status: STATUS-PLANNED,
            resources-allocated: resources-allocated,
            completion-rate: u0,
            health-outcomes: u0
        })
        (var-set program-counter program-id)
        (ok program-id)
    )
)

(define-public (enroll-in-program (program-id uint))
    (let (
        (program (unwrap! (map-get? wellness-programs program-id) ERR-PROGRAM-NOT-FOUND))
    )
        (asserts! (< (get current-participants program) (get max-participants program)) ERR-PROGRAM-FULL)
        (asserts! (is-none (map-get? program-enrollment {program-id: program-id, participant: tx-sender})) ERR-ALREADY-ENROLLED)
        (asserts! (is-eq (get status program) STATUS-ACTIVE) ERR-INVALID-STATUS)
        
        (map-set program-enrollment {program-id: program-id, participant: tx-sender} {
            enrolled-date: stacks-block-height,
            participation-score: u0,
            health-improvement: u0,
            completed: false
        })
        
        (map-set wellness-programs program-id (merge program {
            current-participants: (+ (get current-participants program) u1)
        }))
        
        (ok true)
    )
)

(define-public (update-participation (program-id uint) (participant principal) (score uint) (health-improvement uint))
    (let (
        (program (unwrap! (map-get? wellness-programs program-id) ERR-PROGRAM-NOT-FOUND))
        (enrollment (unwrap! (map-get? program-enrollment {program-id: program-id, participant: participant}) ERR-PROGRAM-NOT-FOUND))
    )
        (asserts! (or (is-eq tx-sender (get coordinator program)) (is-eq tx-sender (var-get admin))) ERR-UNAUTHORIZED)
        
        (map-set program-enrollment {program-id: program-id, participant: participant} (merge enrollment {
            participation-score: score,
            health-improvement: health-improvement,
            completed: (>= score u80)
        }))
        
        (ok true)
    )
)

(define-public (register-wellness-coach (name (string-ascii 100)) (specialization (string-ascii 100)) (certification-level uint))
    (begin
        (map-set wellness-coaches tx-sender {
            name: name,
            specialization: specialization,
            certification-level: certification-level,
            programs-managed: u0,
            participant-satisfaction: u0,
            active: true
        })
        (ok true)
    )
)

(define-public (add-health-resource (resource-name (string-ascii 50)) (content-type (string-ascii 30)) (target-audience (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set health-education-resources resource-name {
            resource-name: resource-name,
            content-type: content-type,
            target-audience: target-audience,
            access-count: u0,
            effectiveness-rating: u5
        })
        (ok true)
    )
)

(define-public (activate-program (program-id uint))
    (let (
        (program (unwrap! (map-get? wellness-programs program-id) ERR-PROGRAM-NOT-FOUND))
    )
        (asserts! (or (is-eq tx-sender (get coordinator program)) (is-eq tx-sender (var-get admin))) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status program) STATUS-PLANNED) ERR-INVALID-STATUS)
        
        (map-set wellness-programs program-id (merge program {
            status: STATUS-ACTIVE
        }))
        
        (ok true)
    )
)

(define-public (complete-program (program-id uint) (completion-rate uint) (health-outcomes uint))
    (let (
        (program (unwrap! (map-get? wellness-programs program-id) ERR-PROGRAM-NOT-FOUND))
    )
        (asserts! (or (is-eq tx-sender (get coordinator program)) (is-eq tx-sender (var-get admin))) ERR-UNAUTHORIZED)
        
        (map-set wellness-programs program-id (merge program {
            status: STATUS-COMPLETED,
            completion-rate: completion-rate,
            health-outcomes: health-outcomes
        }))
        
        (ok true)
    )
)

(define-read-only (get-wellness-program (program-id uint))
    (map-get? wellness-programs program-id)
)

(define-read-only (get-program-enrollment (program-id uint) (participant principal))
    (map-get? program-enrollment {program-id: program-id, participant: participant})
)

(define-read-only (get-wellness-coach (coach principal))
    (map-get? wellness-coaches coach)
)

(define-read-only (get-health-resource (resource-name (string-ascii 50)))
    (map-get? health-education-resources resource-name)
)

(define-read-only (get-program-count)
    (var-get program-counter)
)

(define-read-only (is-program-available (program-id uint))
    (match (map-get? wellness-programs program-id)
        program (and (is-eq (get status program) STATUS-ACTIVE)
                    (< (get current-participants program) (get max-participants program)))
        false
    )
)
