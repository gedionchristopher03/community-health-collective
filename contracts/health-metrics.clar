;; Community Health Collective - Health Metrics Contract
;; Track anonymous community health metrics and trends

(define-data-var metric-counter uint u0)
(define-data-var admin principal tx-sender)

(define-constant ERR-UNAUTHORIZED (err u1100))
(define-constant ERR-INVALID-DATA (err u1101))

(define-map health-metrics uint {
    metric-id: uint,
    metric-type: (string-ascii 50),
    age-group: (string-ascii 20),
    value: uint,
    trend-direction: uint,
    collection-date: uint,
    sample-size: uint,
    confidence-level: uint
})

(define-map population-trends (string-ascii 50) {
    metric-name: (string-ascii 50),
    current-value: uint,
    previous-value: uint,
    trend-percentage: uint,
    last-updated: uint
})

(define-public (record-health-metric (metric-type (string-ascii 50)) (age-group (string-ascii 20)) (value uint) (sample-size uint))
    (let (
        (metric-id (+ (var-get metric-counter) u1))
    )
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set health-metrics metric-id {
            metric-id: metric-id,
            metric-type: metric-type,
            age-group: age-group,
            value: value,
            trend-direction: u0,
            collection-date: stacks-block-height,
            sample-size: sample-size,
            confidence-level: u95
        })
        (var-set metric-counter metric-id)
        (ok metric-id)
    )
)

(define-public (update-population-trend (metric-name (string-ascii 50)) (current-value uint) (previous-value uint))
    (let (
        (trend-percentage (if (> previous-value u0) 
                            (if (> current-value previous-value)
                                (/ (* (- current-value previous-value) u100) previous-value)
                                (/ (* (- previous-value current-value) u100) previous-value))
                            u0))
    )
        (asserts! (is-eq tx-sender (var-get admin)) ERR-UNAUTHORIZED)
        (map-set population-trends metric-name {
            metric-name: metric-name,
            current-value: current-value,
            previous-value: previous-value,
            trend-percentage: trend-percentage,
            last-updated: stacks-block-height
        })
        (ok trend-percentage)
    )
)

(define-read-only (get-health-metric (metric-id uint))
    (map-get? health-metrics metric-id)
)

(define-read-only (get-population-trend (metric-name (string-ascii 50)))
    (map-get? population-trends metric-name)
)

(define-read-only (get-metric-count)
    (var-get metric-counter)
)
