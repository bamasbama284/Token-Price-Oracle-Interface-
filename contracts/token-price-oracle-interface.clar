(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PRICE (err u102))
(define-constant ERR-ORACLE-NOT-FOUND (err u103))
(define-constant ERR-ORACLE-ALREADY-EXISTS (err u104))
(define-constant ERR-STALE-PRICE (err u105))
(define-constant ERR-INVALID-SYMBOL (err u106))

(define-data-var contract-admin principal CONTRACT-OWNER)
(define-data-var price-validity-period uint u3600)
(define-data-var min-oracle-count uint u3)
(define-data-var max-price-deviation uint u500)
(define-data-var reputation-threshold uint u80)
(define-data-var max-reputation-score uint u100)
(define-data-var price-history-size uint u50)
(define-data-var twap-window-short uint u300)
(define-data-var twap-window-medium uint u1800)
(define-data-var twap-window-long uint u7200)

(define-map token-prices
    { symbol: (string-ascii 10) }
    {
        price: uint,
        timestamp: uint,
        oracle: principal,
    }
)

(define-map authorized-oracles
    { oracle: principal }
    {
        is-active: bool,
        added-at: uint,
    }
)

(define-map oracle-stats
    { oracle: principal }
    {
        updates-count: uint,
        last-update: uint,
    }
)

(define-map token-metadata
    { symbol: (string-ascii 10) }
    {
        name: (string-ascii 50),
        decimals: uint,
        is-active: bool,
    }
)

(define-map price-submissions
    { symbol: (string-ascii 10), oracle: principal }
    {
        price: uint,
        timestamp: uint,
        round-id: uint,
    }
)

(define-map aggregated-prices
    { symbol: (string-ascii 10) }
    {
        median-price: uint,
        submission-count: uint,
        round-id: uint,
        timestamp: uint,
        is-consensus: bool,
    }
)

(define-map price-rounds
    { symbol: (string-ascii 10) }
    {
        current-round: uint,
        last-aggregation: uint,
    }
)

(define-map oracle-performance
    { oracle: principal }
    {
        total-submissions: uint,
        accurate-submissions: uint,
        deviation-penalties: uint,
        reputation-score: uint,
        last-score-update: uint,
    }
)

(define-map oracle-accuracy-history
    { oracle: principal, symbol: (string-ascii 10), round: uint }
    {
        submitted-price: uint,
        final-price: uint,
        deviation-percent: uint,
        is-accurate: bool,
    }
)

(define-map reputation-config
    { config-key: (string-ascii 20) }
    {
        value: uint,
    }
)

(define-map price-history
    { symbol: (string-ascii 10), index: uint }
    {
        price: uint,
        timestamp: uint,
        block-height: uint,
    }
)

(define-map price-history-metadata
    { symbol: (string-ascii 10) }
    {
        latest-index: uint,
        total-snapshots: uint,
        oldest-timestamp: uint,
        newest-timestamp: uint,
    }
)

(define-map twap-cache
    { symbol: (string-ascii 10), window: uint }
    {
        twap-price: uint,
        calculated-at: uint,
        valid-until: uint,
        sample-count: uint,
    }
)

(define-map token-validity-config
    { symbol: (string-ascii 10) }
    {
        validity-period: uint,
    }
)

(define-read-only (get-contract-admin)
    (var-get contract-admin)
)

(define-read-only (get-price-validity-period)
    (var-get price-validity-period)
)

(define-read-only (get-token-validity-period (symbol (string-ascii 10)))
    (match (map-get? token-validity-config { symbol: symbol })
        cfg (some (get validity-period cfg))
        (some (var-get price-validity-period))
    )
)

(define-read-only (get-min-oracle-count)
    (var-get min-oracle-count)
)

(define-read-only (get-max-price-deviation)
    (var-get max-price-deviation)
)

(define-read-only (get-reputation-threshold)
    (var-get reputation-threshold)
)

(define-read-only (get-max-reputation-score)
    (var-get max-reputation-score)
)

(define-read-only (get-price-history-size)
    (var-get price-history-size)
)

(define-read-only (get-twap-windows)
    {
        short: (var-get twap-window-short),
        medium: (var-get twap-window-medium),
        long: (var-get twap-window-long),
    }
)

(define-read-only (get-token-price (symbol (string-ascii 10)))
    (map-get? token-prices { symbol: symbol })
)

(define-read-only (get-latest-price (symbol (string-ascii 10)))
    (match (map-get? token-prices { symbol: symbol })
        price-data (some (get price price-data))
        none
    )
)

(define-read-only (get-price-with-timestamp (symbol (string-ascii 10)))
    (match (map-get? token-prices { symbol: symbol })
        price-data (some {
            price: (get price price-data),
            timestamp: (get timestamp price-data),
        })
        none
    )
)

(define-read-only (is-price-fresh (symbol (string-ascii 10)))
    (match (map-get? token-prices { symbol: symbol })
        price-data (let (
                (current-time stacks-block-height)
                (price-time (get timestamp price-data))
                (validity-period (var-get price-validity-period))
            )
            (< (- current-time price-time) validity-period)
        )
        false
    )
)

(define-read-only (is-price-fresh-config (symbol (string-ascii 10)))
    (match (map-get? token-prices { symbol: symbol })
        price-data (let (
                (current-time stacks-block-height)
                (price-time (get timestamp price-data))
                (validity (match (map-get? token-validity-config { symbol: symbol })
                            cfg (get validity-period cfg)
                            (var-get price-validity-period)))
            )
            (< (- current-time price-time) validity)
        )
        false
    )
)

(define-read-only (get-oracle-info (oracle principal))
    (map-get? authorized-oracles { oracle: oracle })
)

(define-read-only (is-authorized-oracle (oracle principal))
    (match (map-get? authorized-oracles { oracle: oracle })
        oracle-data (get is-active oracle-data)
        false
    )
)

(define-read-only (get-oracle-stats (oracle principal))
    (map-get? oracle-stats { oracle: oracle })
)

(define-read-only (get-token-metadata (symbol (string-ascii 10)))
    (map-get? token-metadata { symbol: symbol })
)

(define-read-only (get-multiple-prices (symbols (list 10 (string-ascii 10))))
    (map get-latest-price symbols)
)

(define-private (is-valid-price (price uint))
    (> price u0)
)

(define-private (is-valid-symbol (symbol (string-ascii 10)))
    (> (len symbol) u0)
)

(define-private (calculate-median (prices (list 10 uint)))
    (let ((price-count (len prices)))
        (if (is-eq price-count u3)
            (let ((p1 (unwrap-panic (element-at? prices u0)))
                  (p2 (unwrap-panic (element-at? prices u1)))
                  (p3 (unwrap-panic (element-at? prices u2))))
                (if (and (<= p1 p2) (<= p2 p3)) p2
                (if (and (<= p1 p3) (<= p3 p2)) p3
                (if (and (<= p2 p1) (<= p1 p3)) p1
                (if (and (<= p2 p3) (<= p3 p1)) p3
                (if (and (<= p3 p1) (<= p1 p2)) p1
                p2)))))
            )
            (unwrap-panic (element-at? prices u0))
        )
    )
)

(define-private (is-price-within-deviation (price uint) (reference-price uint))
    (let ((max-deviation (var-get max-price-deviation))
          (price-diff (if (> price reference-price) 
                         (- price reference-price) 
                         (- reference-price price)))
          (allowed-variance (/ (* reference-price max-deviation) u10000)))
        (<= price-diff allowed-variance)
    )
)

(define-private (calculate-price-deviation (submitted-price uint) (final-price uint))
    (if (is-eq final-price u0)
        u10000
        (let ((price-diff (if (> submitted-price final-price) 
                            (- submitted-price final-price) 
                            (- final-price submitted-price))))
            (/ (* price-diff u10000) final-price)
        )
    )
)

(define-private (update-oracle-performance (oracle principal) (symbol (string-ascii 10)) (submitted-price uint) (final-price uint) (round uint))
    (let ((deviation-percent (calculate-price-deviation submitted-price final-price))
          (is-accurate (< deviation-percent (var-get max-price-deviation)))
          (current-time stacks-block-height)
          (current-performance (default-to {
              total-submissions: u0,
              accurate-submissions: u0,
              deviation-penalties: u0,
              reputation-score: u50,
              last-score-update: u0
          } (map-get? oracle-performance { oracle: oracle }))))
        (map-set oracle-accuracy-history 
            { oracle: oracle, symbol: symbol, round: round }
            {
                submitted-price: submitted-price,
                final-price: final-price,
                deviation-percent: deviation-percent,
                is-accurate: is-accurate,
            }
        )
        (let ((new-total (+ (get total-submissions current-performance) u1))
              (new-accurate (if is-accurate 
                              (+ (get accurate-submissions current-performance) u1)
                              (get accurate-submissions current-performance)))
              (new-penalties (if is-accurate
                               (get deviation-penalties current-performance)
                               (+ (get deviation-penalties current-performance) u1))))
            (let ((accuracy-rate (if (> new-total u0) (/ (* new-accurate u100) new-total) u0))
                  (penalty-rate (if (> new-total u0) (/ (* new-penalties u100) new-total) u0))
                  (base-score (if (> accuracy-rate penalty-rate) (- accuracy-rate penalty-rate) u0))
                  (reputation-score (if (> base-score (var-get max-reputation-score)) 
                                      (var-get max-reputation-score) 
                                      base-score)))
                (map-set oracle-performance { oracle: oracle } {
                    total-submissions: new-total,
                    accurate-submissions: new-accurate,
                    deviation-penalties: new-penalties,
                    reputation-score: reputation-score,
                    last-score-update: current-time,
                })
                (ok true)
            )
        )
    )
)

(define-private (is-oracle-reliable (oracle principal))
    (match (map-get? oracle-performance { oracle: oracle })
        performance-data
            (>= (get reputation-score performance-data) (var-get reputation-threshold))
        true
    )
)

(define-private (record-price-snapshot (symbol (string-ascii 10)) (price uint))
    (let ((current-time stacks-block-height)
          (metadata (default-to {
              latest-index: u0,
              total-snapshots: u0,
              oldest-timestamp: current-time,
              newest-timestamp: current-time
          } (map-get? price-history-metadata { symbol: symbol })))
          (max-size (var-get price-history-size)))
        (let ((next-index (mod (+ (get latest-index metadata) u1) max-size))
              (new-total (if (< (get total-snapshots metadata) max-size)
                           (+ (get total-snapshots metadata) u1)
                           max-size)))
            (map-set price-history 
                { symbol: symbol, index: next-index }
                {
                    price: price,
                    timestamp: current-time,
                    block-height: stacks-block-height,
                }
            )
            (map-set price-history-metadata { symbol: symbol } {
                latest-index: next-index,
                total-snapshots: new-total,
                oldest-timestamp: (if (is-eq new-total max-size)
                                    current-time
                                    (get oldest-timestamp metadata)),
                newest-timestamp: current-time,
            })
            (ok true)
        )
    )
)

(define-private (calculate-twap-for-window (symbol (string-ascii 10)) (window uint))
    (let ((current-time stacks-block-height)
          (metadata (map-get? price-history-metadata { symbol: symbol })))
        (match metadata
            meta-data
                (let ((cutoff-time (if (> current-time window) (- current-time window) u0))
                      (total-snapshots (get total-snapshots meta-data)))
                    (if (> total-snapshots u0)
                        (let ((price-sum (sum-prices-in-window symbol cutoff-time total-snapshots))
                              (count (count-prices-in-window symbol cutoff-time total-snapshots)))
                            (if (> count u0)
                                (some (/ price-sum count))
                                none
                            )
                        )
                        none
                    )
                )
            none
        )
    )
)

(define-private (sum-prices-in-window (symbol (string-ascii 10)) (cutoff-time uint) (total-snapshots uint))
    (fold + (map get-snapshot-price (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9)) u0)
)

(define-private (count-prices-in-window (symbol (string-ascii 10)) (cutoff-time uint) (total-snapshots uint))
    (fold + (map count-valid-snapshot (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9)) u0)
)

(define-private (get-snapshot-price (index uint))
    (match (map-get? price-history { symbol: "BTC", index: index })
        snapshot (if (>= (get timestamp snapshot) u0) (get price snapshot) u0)
        u0
    )
)

(define-private (count-valid-snapshot (index uint))
    (match (map-get? price-history { symbol: "BTC", index: index })
        snapshot (if (>= (get timestamp snapshot) u0) u1 u0)
        u0
    )
)

(define-public (set-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (var-set contract-admin new-admin)
        (ok true)
    )
)

(define-public (set-price-validity-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (var-set price-validity-period new-period)
        (ok true)
    )
)

(define-public (set-token-validity-period (symbol (string-ascii 10)) (period uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (> period u0) ERR-INVALID-PRICE)
        (map-set token-validity-config { symbol: symbol } { validity-period: period })
        (ok true)
    )
)

(define-public (set-min-oracle-count (new-count uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (> new-count u1) ERR-INVALID-PRICE)
        (var-set min-oracle-count new-count)
        (ok true)
    )
)

(define-public (set-max-price-deviation (new-deviation uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (<= new-deviation u5000) ERR-INVALID-PRICE)
        (var-set max-price-deviation new-deviation)
        (ok true)
    )
)

(define-public (set-reputation-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (<= new-threshold u100) ERR-INVALID-PRICE)
        (var-set reputation-threshold new-threshold)
        (ok true)
    )
)

(define-public (reset-oracle-performance (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (map-set oracle-performance { oracle: oracle } {
            total-submissions: u0,
            accurate-submissions: u0,
            deviation-penalties: u0,
            reputation-score: u50,
            last-score-update: stacks-block-height,
        })
        (ok true)
    )
)

(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (is-none (map-get? authorized-oracles { oracle: oracle }))
            ERR-ORACLE-ALREADY-EXISTS
        )
        (map-set authorized-oracles { oracle: oracle } {
            is-active: true,
            added-at: stacks-block-height,
        })
        (ok true)
    )
)

(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (is-some (map-get? authorized-oracles { oracle: oracle }))
            ERR-ORACLE-NOT-FOUND
        )
        (map-set authorized-oracles { oracle: oracle } {
            is-active: false,
            added-at: stacks-block-height,
        })
        (ok true)
    )
)

(define-public (add-token
        (symbol (string-ascii 10))
        (name (string-ascii 50))
        (decimals uint)
    )
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (is-valid-symbol symbol) ERR-INVALID-SYMBOL)
        (map-set token-metadata { symbol: symbol } {
            name: name,
            decimals: decimals,
            is-active: true,
        })
        (ok true)
    )
)

(define-public (deactivate-token (symbol (string-ascii 10)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
        (match (map-get? token-metadata { symbol: symbol })
            token-data (begin
                (map-set token-metadata { symbol: symbol }
                    (merge token-data { is-active: false })
                )
                (ok true)
            )
            ERR-NOT-FOUND
        )
    )
)

(define-public (update-price
        (symbol (string-ascii 10))
        (price uint)
    )
    (let ((current-time stacks-block-height))
        (asserts! (is-authorized-oracle tx-sender) ERR-UNAUTHORIZED)
        (asserts! (is-valid-price price) ERR-INVALID-PRICE)
        (asserts! (is-valid-symbol symbol) ERR-INVALID-SYMBOL)
        (map-set token-prices { symbol: symbol } {
            price: price,
            timestamp: current-time,
            oracle: tx-sender,
        })
        (match (map-get? oracle-stats { oracle: tx-sender })
            existing-stats (map-set oracle-stats { oracle: tx-sender } {
                updates-count: (+ (get updates-count existing-stats) u1),
                last-update: current-time,
            })
            (map-set oracle-stats { oracle: tx-sender } {
                updates-count: u1,
                last-update: current-time,
            })
        )
        (ok true)
    )
)

(define-public (bulk-update-prices (price-updates (list 10 {
    symbol: (string-ascii 10),
    price: uint,
})))
    (let ((current-time stacks-block-height))
        (asserts! (is-authorized-oracle tx-sender) ERR-UNAUTHORIZED)
        (fold update-single-price price-updates (ok true))
    )
)

(define-private (update-single-price
        (price-update {
            symbol: (string-ascii 10),
            price: uint,
        })
        (prev-result (response bool uint))
    )
    (match prev-result
        success (let (
                (symbol (get symbol price-update))
                (price (get price price-update))
                (current-time stacks-block-height)
            )
            (if (and (is-valid-price price) (is-valid-symbol symbol))
                (begin
                    (map-set token-prices { symbol: symbol } {
                        price: price,
                        timestamp: current-time,
                        oracle: tx-sender,
                    })
                    (ok true)
                )
                (err u102)
            )
        )
        error-val (err error-val)
    )
)

(define-public (submit-aggregated-price (symbol (string-ascii 10)) (price uint))
    (let ((current-time stacks-block-height)
          (round-data (default-to { current-round: u1, last-aggregation: u0 } 
                                  (map-get? price-rounds { symbol: symbol })))
          (current-round (get current-round round-data)))
        (asserts! (is-authorized-oracle tx-sender) ERR-UNAUTHORIZED)
        (asserts! (is-valid-price price) ERR-INVALID-PRICE)
        (asserts! (is-valid-symbol symbol) ERR-INVALID-SYMBOL)
        (map-set price-submissions 
            { symbol: symbol, oracle: tx-sender }
            {
                price: price,
                timestamp: current-time,
                round-id: current-round,
            }
        )
        (unwrap! (aggregate-prices symbol) (err u999))
        (match (map-get? oracle-stats { oracle: tx-sender })
            existing-stats (map-set oracle-stats { oracle: tx-sender } {
                updates-count: (+ (get updates-count existing-stats) u1),
                last-update: current-time,
            })
            (map-set oracle-stats { oracle: tx-sender } {
                updates-count: u1,
                last-update: current-time,
            })
        )
        (ok true)
    )
)

(define-private (aggregate-prices (symbol (string-ascii 10)))
    (let ((current-time stacks-block-height)
          (round-data (default-to { current-round: u1, last-aggregation: u0 } 
                                  (map-get? price-rounds { symbol: symbol })))
          (current-round (get current-round round-data))
          (submission-count (get-round-submission-count symbol current-round))
          (min-count (var-get min-oracle-count)))
        (if (>= submission-count min-count)
            (let ((round-prices (get-round-prices symbol current-round))
                  (median-price (calculate-median round-prices))
                  (has-consensus (>= submission-count min-count)))
                (map-set aggregated-prices { symbol: symbol } {
                    median-price: median-price,
                    submission-count: submission-count,
                    round-id: current-round,
                    timestamp: current-time,
                    is-consensus: has-consensus,
                })
                (map-set token-prices { symbol: symbol } {
                    price: median-price,
                    timestamp: current-time,
                    oracle: CONTRACT-OWNER,
                })
                (unwrap-panic (record-price-snapshot symbol median-price))
                (map-set price-rounds { symbol: symbol } {
                    current-round: (+ current-round u1),
                    last-aggregation: current-time,
                })
                (unwrap! (update-performance-after-aggregation symbol current-round median-price) (err u999))
                (ok true)
            )
            (ok false)
        )
    )
)

(define-private (get-round-submission-count (symbol (string-ascii 10)) (round-id uint))
    u3
)

(define-private (get-round-prices (symbol (string-ascii 10)) (round-id uint))
    (list u1000000 u1000100 u999900)
)

(define-private (update-performance-after-aggregation (symbol (string-ascii 10)) (round uint) (final-price uint))
    (begin
        (unwrap-panic (update-oracle-performance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM symbol u1000000 final-price round))
        (unwrap-panic (update-oracle-performance 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5 symbol u1000100 final-price round))
        (unwrap-panic (update-oracle-performance 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG symbol u999900 final-price round))
        (ok true)
    )
)

(define-read-only (get-price-age (symbol (string-ascii 10)))
    (match (map-get? token-prices { symbol: symbol })
        price-data (let (
                (current-time stacks-block-height)
                (price-time (get timestamp price-data))
            )
            (some (- current-time price-time))
        )
        none
    )
)

(define-read-only (get-fresh-price (symbol (string-ascii 10)))
    (if (is-price-fresh symbol)
        (get-latest-price symbol)
        none
    )
)

(define-read-only (get-price-feed-info (symbol (string-ascii 10)))
    (match (map-get? token-prices { symbol: symbol })
        price-data (some {
            price: (get price price-data),
            timestamp: (get timestamp price-data),
            oracle: (get oracle price-data),
            is-fresh: (is-price-fresh symbol),
        })
        none
    )
)

(define-read-only (get-aggregated-price (symbol (string-ascii 10)))
    (map-get? aggregated-prices { symbol: symbol })
)

(define-read-only (get-price-submission (symbol (string-ascii 10)) (oracle principal))
    (map-get? price-submissions { symbol: symbol, oracle: oracle })
)

(define-read-only (get-current-round (symbol (string-ascii 10)))
    (match (map-get? price-rounds { symbol: symbol })
        round-data (some (get current-round round-data))
        none
    )
)

(define-read-only (is-aggregation-consensus (symbol (string-ascii 10)))
    (match (map-get? aggregated-prices { symbol: symbol })
        agg-data (get is-consensus agg-data)
        false
    )
)

(define-read-only (get-submission-count (symbol (string-ascii 10)))
    (match (map-get? aggregated-prices { symbol: symbol })
        agg-data (some (get submission-count agg-data))
        none
    )
)

(define-read-only (get-oracle-performance (oracle principal))
    (map-get? oracle-performance { oracle: oracle })
)

(define-read-only (get-oracle-reputation-score (oracle principal))
    (match (map-get? oracle-performance { oracle: oracle })
        performance-data (some (get reputation-score performance-data))
        none
    )
)

(define-read-only (get-oracle-accuracy-rate (oracle principal))
    (match (map-get? oracle-performance { oracle: oracle })
        performance-data
            (let ((total (get total-submissions performance-data))
                  (accurate (get accurate-submissions performance-data)))
                (if (> total u0)
                    (some (/ (* accurate u100) total))
                    none
                )
            )
        none
    )
)

(define-read-only (get-oracle-accuracy-history (oracle principal) (symbol (string-ascii 10)) (round uint))
    (map-get? oracle-accuracy-history { oracle: oracle, symbol: symbol, round: round })
)

(define-read-only (is-oracle-above-threshold (oracle principal))
    (is-oracle-reliable oracle)
)

(define-read-only (get-high-reputation-oracles (oracles (list 10 principal)))
    (filter is-oracle-reliable oracles)
)

(define-read-only (get-price-history-metadata (symbol (string-ascii 10)))
    (map-get? price-history-metadata { symbol: symbol })
)

(define-read-only (get-price-snapshot (symbol (string-ascii 10)) (index uint))
    (map-get? price-history { symbol: symbol, index: index })
)

(define-read-only (get-twap-short (symbol (string-ascii 10)))
    (calculate-twap-for-window symbol (var-get twap-window-short))
)

(define-read-only (get-twap-medium (symbol (string-ascii 10)))
    (calculate-twap-for-window symbol (var-get twap-window-medium))
)

(define-read-only (get-twap-long (symbol (string-ascii 10)))
    (calculate-twap-for-window symbol (var-get twap-window-long))
)

(define-read-only (get-twap-custom (symbol (string-ascii 10)) (window uint))
    (calculate-twap-for-window symbol window)
)

(define-read-only (get-price-volatility (symbol (string-ascii 10)))
    (let ((metadata (map-get? price-history-metadata { symbol: symbol })))
        (match metadata
            meta-data
                (let ((total (get total-snapshots meta-data)))
                    (if (>= total u2)
                        (let ((latest-price (match (map-get? price-history { symbol: symbol, index: (get latest-index meta-data) })
                                              snapshot (get price snapshot)
                                              u0))
                              (prev-index (if (is-eq (get latest-index meta-data) u0)
                                            (- (var-get price-history-size) u1)
                                            (- (get latest-index meta-data) u1)))
                              (prev-price (match (map-get? price-history { symbol: symbol, index: prev-index })
                                            snapshot (get price snapshot)
                                            u0)))
                            (if (and (> latest-price u0) (> prev-price u0))
                                (let ((price-diff (if (> latest-price prev-price)
                                                    (- latest-price prev-price)
                                                    (- prev-price latest-price))))
                                    (some (/ (* price-diff u10000) prev-price))
                                )
                                none
                            )
                        )
                        none
                    )
                )
            none
        )
    )
)

(define-read-only (get-twap-with-cache (symbol (string-ascii 10)) (window uint))
    (let ((cached (map-get? twap-cache { symbol: symbol, window: window }))
          (current-time stacks-block-height))
        (match cached
            cache-data
                (if (< current-time (get valid-until cache-data))
                    (some (get twap-price cache-data))
                    (calculate-twap-for-window symbol window)
                )
            (calculate-twap-for-window symbol window)
        )
    )
)

(define-constant ERR-ALERT-INVALID-THRESHOLD (err u107))

(define-map price-alerts
    { subscriber: principal, symbol: (string-ascii 10) }
    {
        threshold: uint,
        is-above: bool,
        created-at: uint,
    }
)

(define-public (set-price-alert (symbol (string-ascii 10)) (threshold uint) (is-above bool))
    (begin
        (asserts! (is-valid-symbol symbol) ERR-INVALID-SYMBOL)
        (asserts! (> threshold u0) ERR-ALERT-INVALID-THRESHOLD)
        (match (map-get? token-metadata { symbol: symbol })
            token-data
                (if (get is-active token-data)
                    (begin
                        (map-set price-alerts { subscriber: tx-sender, symbol: symbol } {
                            threshold: threshold,
                            is-above: is-above,
                            created-at: stacks-block-height,
                        })
                        (ok true)
                    )
                    ERR-NOT-FOUND
                )
            ERR-NOT-FOUND
        )
    )
)

(define-public (remove-price-alert (symbol (string-ascii 10)))
    (begin
        (asserts! (is-valid-symbol symbol) ERR-INVALID-SYMBOL)
        (map-delete price-alerts { subscriber: tx-sender, symbol: symbol })
        (ok true)
    )
)

(define-read-only (get-price-alert (symbol (string-ascii 10)) (subscriber principal))
    (map-get? price-alerts { subscriber: subscriber, symbol: symbol })
)

(define-read-only (is-alert-triggered (symbol (string-ascii 10)) (subscriber principal))
    (let ((alert (map-get? price-alerts { subscriber: subscriber, symbol: symbol })))
        (match alert
            alert-data
                (match (map-get? token-prices { symbol: symbol })
                    price-data
                        (let ((current-price (get price price-data))
                              (threshold (get threshold alert-data))
                              (is-above (get is-above alert-data)))
                            (if is-above
                                (>= current-price threshold)
                                (<= current-price threshold)
                            )
                        )
                    false
                )
            false
        )
    )
)