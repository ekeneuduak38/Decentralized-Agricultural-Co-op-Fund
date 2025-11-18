(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_FARMER (err u101))
(define-constant ERR_NOT_FARMER (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_REQUEST_NOT_FOUND (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_VOTING_ENDED (err u107))
(define-constant ERR_REQUEST_NOT_ACTIVE (err u108))
(define-constant ERR_INVALID_RECIPIENT (err u109))
(define-constant ERR_INVALID_WEATHER_DATA (err u110))

(define-constant ERR_NO_ACTIVE_LOAN (err u202))
(define-constant ERR_REPUTATION_TOO_LOW (err u203))

(define-constant ERR_MILESTONE_NOT_FOUND (err u111))
(define-constant ERR_MILESTONE_ALREADY_VERIFIED (err u112))
(define-constant ERR_ALL_MILESTONES_COMPLETED (err u113))
(define-constant ERR_PREVIOUS_MILESTONE_INCOMPLETE (err u114))
(define-constant ERR_INVALID_MILESTONE_COUNT (err u115))

(define-data-var min-reputation-score uint u0)
(define-data-var max-reputation-score uint u1000)
(define-data-var reputation-threshold-large-loan uint u500)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-treasury uint u0)
(define-data-var farmer-count uint u0)
(define-data-var request-id-nonce uint u0)
(define-data-var min-votes-required uint u3)
(define-data-var voting-duration-blocks uint u144)

(define-map farmers principal 
  {
    registered-at: uint,
    total-contributed: uint,
    location: (string-ascii 50),
    farm-size: uint,
    active: bool
  })

(define-map fund-requests uint
  {
    farmer: principal,
    amount: uint,
    purpose: (string-ascii 100),
    weather-condition: (string-ascii 20),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),
    executed: bool
  })

(define-map votes {request-id: uint, voter: principal} bool)

(define-map weather-conditions (string-ascii 20) uint)

(define-map treasury-contributions principal uint)

(define-read-only (get-contract-owner)
  (var-get contract-owner))

(define-read-only (get-total-treasury)
  (var-get total-treasury))

(define-read-only (get-farmer-count)
  (var-get farmer-count))

(define-read-only (get-farmer-info (farmer principal))
  (map-get? farmers farmer))

(define-read-only (get-fund-request (request-id uint))
  (map-get? fund-requests request-id))

(define-read-only (has-voted (request-id uint) (voter principal))
  (is-some (map-get? votes {request-id: request-id, voter: voter})))

(define-read-only (get-weather-multiplier (condition (string-ascii 20)))
  (default-to u100 (map-get? weather-conditions condition)))

(define-read-only (is-farmer (user principal))
  (match (map-get? farmers user)
    farmer-data (get active farmer-data)
    false))

(define-read-only (calculate-required-votes)
  (let ((total-farmers (var-get farmer-count)))
    (if (> total-farmers u0)
      (+ (/ total-farmers u2) u1)
      u1)))

(define-private (init-weather-conditions)
  (begin
    (map-set weather-conditions "drought" u150)
    (map-set weather-conditions "flood" u130)
    (map-set weather-conditions "storm" u120)
    (map-set weather-conditions "normal" u100)
    (map-set weather-conditions "optimal" u80)
    true))

(define-public (register-farmer (location (string-ascii 50)) (farm-size uint))
  (let ((sender tx-sender))
    (asserts! (is-none (map-get? farmers sender)) ERR_ALREADY_FARMER)
    (asserts! (> farm-size u0) ERR_INVALID_AMOUNT)
    (map-set farmers sender
      {
        registered-at: stacks-block-height,
        total-contributed: u0,
        location: location,
        farm-size: farm-size,
        active: true
      })
    (var-set farmer-count (+ (var-get farmer-count) u1))
    (ok true)))

(define-public (contribute-to-treasury (amount uint))
  (let ((sender tx-sender))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-farmer sender) ERR_NOT_FARMER)
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    (var-set total-treasury (+ (var-get total-treasury) amount))
    (match (map-get? farmers sender)
      farmer-data
      (begin
        (map-set farmers sender
          (merge farmer-data {total-contributed: (+ (get total-contributed farmer-data) amount)}))
        true)
      false)
    (map-set treasury-contributions sender 
      (+ amount (default-to u0 (map-get? treasury-contributions sender))))
    (ok true)))

(define-public (create-fund-request 
  (amount uint) 
  (purpose (string-ascii 100)) 
  (weather-condition (string-ascii 20)))
  (let (
    (sender tx-sender)
    (request-id (+ (var-get request-id-nonce) u1))
    (current-block stacks-block-height)
    (voting-end (+ current-block (var-get voting-duration-blocks)))
  )
    (asserts! (is-farmer sender) ERR_NOT_FARMER)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get total-treasury)) ERR_INSUFFICIENT_FUNDS)
    (asserts! (> (get-weather-multiplier weather-condition) u0) ERR_INVALID_WEATHER_DATA)
    
    (map-set fund-requests request-id
      {
        farmer: sender,
        amount: amount,
        purpose: purpose,
        weather-condition: weather-condition,
        created-at: current-block,
        voting-ends-at: voting-end,
        votes-for: u0,
        votes-against: u0,
        status: "active",
        executed: false
      })
    
    (var-set request-id-nonce request-id)
    (ok request-id)))

(define-public (vote-on-request (request-id uint) (vote-for bool))
  (let (
    (sender tx-sender)
    (request (unwrap! (map-get? fund-requests request-id) ERR_REQUEST_NOT_FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-farmer sender) ERR_NOT_FARMER)
    (asserts! (not (has-voted request-id sender)) ERR_ALREADY_VOTED)
    (asserts! (<= current-block (get voting-ends-at request)) ERR_VOTING_ENDED)
    (asserts! (is-eq (get status request) "active") ERR_REQUEST_NOT_ACTIVE)
    
    (map-set votes {request-id: request-id, voter: sender} vote-for)
    
    (if vote-for
      (map-set fund-requests request-id
        (merge request {votes-for: (+ (get votes-for request) u1)}))
      (map-set fund-requests request-id
        (merge request {votes-against: (+ (get votes-against request) u1)})))
    
    (ok true)))

(define-public (execute-request (request-id uint))
  (let (
    (request (unwrap! (map-get? fund-requests request-id) ERR_REQUEST_NOT_FOUND))
    (current-block stacks-block-height)
    (required-votes (calculate-required-votes))
    (weather-multiplier (get-weather-multiplier (get weather-condition request)))
    (adjusted-amount (/ (* (get amount request) weather-multiplier) u100))
  )
    (asserts! (>= current-block (get voting-ends-at request)) ERR_VOTING_ENDED)
    (asserts! (is-eq (get status request) "active") ERR_REQUEST_NOT_ACTIVE)
    (asserts! (not (get executed request)) ERR_REQUEST_NOT_ACTIVE)
    
    (if (>= (get votes-for request) required-votes)
      (begin
        (asserts! (>= (var-get total-treasury) adjusted-amount) ERR_INSUFFICIENT_FUNDS)
        (try! (as-contract (stx-transfer? adjusted-amount tx-sender (get farmer request))))
        (var-set total-treasury (- (var-get total-treasury) adjusted-amount))
        (map-set fund-requests request-id
          (merge request {status: "approved", executed: true}))
        (ok "approved"))
      (begin
        (map-set fund-requests request-id
          (merge request {status: "rejected", executed: true}))
        (ok "rejected")))))

(define-public (emergency-withdraw (amount uint) (recipient principal))
  (let ((sender tx-sender))
    (asserts! (is-eq sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get total-treasury)) ERR_INSUFFICIENT_FUNDS)
    (asserts! (not (is-eq recipient (as-contract tx-sender))) ERR_INVALID_RECIPIENT)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set total-treasury (- (var-get total-treasury) amount))
    (ok true)))

(define-public (update-weather-multiplier (condition (string-ascii 20)) (multiplier uint))
  (let ((sender tx-sender))
    (asserts! (is-eq sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (asserts! (> multiplier u0) ERR_INVALID_AMOUNT)
    (map-set weather-conditions condition multiplier)
    (ok true)))

(define-public (deactivate-farmer (farmer principal))
  (let ((sender tx-sender))
    (asserts! (is-eq sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (match (map-get? farmers farmer)
      farmer-data
      (begin
        (map-set farmers farmer (merge farmer-data {active: false}))
        (var-set farmer-count (- (var-get farmer-count) u1))
        (ok true))
      ERR_NOT_FARMER)))

(define-public (update-voting-parameters (min-votes uint) (duration-blocks uint))
  (let ((sender tx-sender))
    (asserts! (is-eq sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (asserts! (> min-votes u0) ERR_INVALID_AMOUNT)
    (asserts! (> duration-blocks u0) ERR_INVALID_AMOUNT)
    (var-set min-votes-required min-votes)
    (var-set voting-duration-blocks duration-blocks)
    (ok true)))

(define-public (transfer-ownership (new-owner principal))
  (let ((sender tx-sender))
    (asserts! (is-eq sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq new-owner sender)) ERR_INVALID_RECIPIENT)
    (var-set contract-owner new-owner)
    (ok true)))

(define-read-only (get-request-status (request-id uint))
  (match (map-get? fund-requests request-id)
    request
    (if (get executed request)
      (get status request)
      (if (> stacks-block-height (get voting-ends-at request))
        (if (>= (get votes-for request) (calculate-required-votes))
          "ready-for-approval"
          "ready-for-rejection")
        "voting-active"))
    "not-found"))

(define-read-only (get-farmer-contribution (farmer principal))
  (default-to u0 (map-get? treasury-contributions farmer)))

(define-read-only (get-voting-info (request-id uint))
  (match (map-get? fund-requests request-id)
    request
    (some {
      votes-for: (get votes-for request),
      votes-against: (get votes-against request),
      required-votes: (calculate-required-votes),
      voting-ends-at: (get voting-ends-at request),
      current-block: stacks-block-height
    })
    none))

(define-map farmer-reputation principal
  {
    score: uint,
    loans-taken: uint,
    loans-repaid: uint,
    total-borrowed: uint,
    total-repaid: uint,
    active-loan-amount: uint,
    last-activity: uint
  })

(define-map repayment-history 
  {farmer: principal, loan-index: uint}
  {
    original-amount: uint,
    repaid-amount: uint,
    interest-paid: uint,
    repaid-at: uint
  })

(define-read-only (get-farmer-reputation (farmer principal))
  (map-get? farmer-reputation farmer))

(define-read-only (get-repayment-record (farmer principal) (loan-index uint))
  (map-get? repayment-history {farmer: farmer, loan-index: loan-index}))

(define-read-only (calculate-max-borrowable (farmer principal))
  (let (
    (reputation-data (unwrap! (map-get? farmer-reputation farmer) u0))
    (base-limit u100000)
    (score (get score reputation-data))
  )
    (if (>= score (var-get reputation-threshold-large-loan))
      (* base-limit u5)
      (if (>= score u200)
        (* base-limit u2)
        base-limit))))

(define-read-only (has-active-loan (farmer principal))
  (match (map-get? farmer-reputation farmer)
    reputation (> (get active-loan-amount reputation) u0)
    false))

(define-public (initialize-reputation (farmer principal))
  (begin
    (asserts! (is-none (map-get? farmer-reputation farmer)) (err u204))
    (map-set farmer-reputation farmer
      {
        score: u100,
        loans-taken: u0,
        loans-repaid: u0,
        total-borrowed: u0,
        total-repaid: u0,
        active-loan-amount: u0,
        last-activity: stacks-block-height
      })
    (ok true)))

(define-public (record-loan (farmer principal) (amount uint))
  (let (
    (reputation-data (unwrap! (map-get? farmer-reputation farmer) ERR_NOT_FARMER))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (map-set farmer-reputation farmer
      (merge reputation-data {
        loans-taken: (+ (get loans-taken reputation-data) u1),
        total-borrowed: (+ (get total-borrowed reputation-data) amount),
        active-loan-amount: (+ (get active-loan-amount reputation-data) amount),
        last-activity: stacks-block-height
      }))
    (ok true)))

(define-public (record-repayment (farmer principal) (amount uint) (interest uint))
  (let (
    (reputation-data (unwrap! (map-get? farmer-reputation farmer) ERR_NOT_FARMER))
    (total-repayment (+ amount interest))
    (active-loan (get active-loan-amount reputation-data))
    (new-score (+ (get score reputation-data) u50))
    (loan-index (get loans-repaid reputation-data))
  )
    (asserts! (> active-loan u0) ERR_NO_ACTIVE_LOAN)
    (asserts! (>= total-repayment active-loan) ERR_INVALID_AMOUNT)
    
    (map-set repayment-history {farmer: farmer, loan-index: loan-index}
      {
        original-amount: active-loan,
        repaid-amount: amount,
        interest-paid: interest,
        repaid-at: stacks-block-height
      })
    
    (map-set farmer-reputation farmer
      (merge reputation-data {
        score: (if (<= new-score (var-get max-reputation-score)) 
                 new-score 
                 (var-get max-reputation-score)),
        loans-repaid: (+ loan-index u1),
        total-repaid: (+ (get total-repaid reputation-data) total-repayment),
        active-loan-amount: u0,
        last-activity: stacks-block-height
      }))
    (ok true)))

(define-map milestone-requests uint
  {
    farmer: principal,
    total-amount: uint,
    purpose: (string-ascii 100),
    created-at: uint,
    total-milestones: uint,
    completed-milestones: uint,
    active: bool
  })

(define-map milestones {request-id: uint, milestone-index: uint}
  {
    description: (string-ascii 80),
    amount: uint,
    verified: bool,
    verified-by: (optional principal),
    verified-at: (optional uint)
  })

(define-data-var milestone-request-nonce uint u0)

(define-read-only (get-milestone-request (request-id uint))
  (map-get? milestone-requests request-id))

(define-read-only (get-milestone (request-id uint) (milestone-index uint))
  (map-get? milestones {request-id: request-id, milestone-index: milestone-index}))

(define-read-only (get-next-milestone (request-id uint))
  (match (map-get? milestone-requests request-id)
    request-data
    (some (+ (get completed-milestones request-data) u1))
    none))

(define-public (create-milestone-request 
  (purpose (string-ascii 100))
  (milestone-descriptions (list 5 (string-ascii 80)))
  (milestone-amounts (list 5 uint)))
  (let (
    (sender tx-sender)
    (request-id (+ (var-get milestone-request-nonce) u1))
    (milestone-count (len milestone-descriptions))
    (total-amount (fold + milestone-amounts u0))
  )
    (asserts! (is-farmer sender) ERR_NOT_FARMER)
    (asserts! (and (> milestone-count u0) (<= milestone-count u5)) ERR_INVALID_MILESTONE_COUNT)
    (asserts! (is-eq milestone-count (len milestone-amounts)) ERR_INVALID_AMOUNT)
    (asserts! (<= total-amount (var-get total-treasury)) ERR_INSUFFICIENT_FUNDS)
    
    (map-set milestone-requests request-id
      {
        farmer: sender,
        total-amount: total-amount,
        purpose: purpose,
        created-at: stacks-block-height,
        total-milestones: milestone-count,
        completed-milestones: u0,
        active: true
      })
    
    (set-milestone-data 
      {request-id: request-id, descriptions: milestone-descriptions, amounts: milestone-amounts, index: u0}
      true)
    
    (var-set milestone-request-nonce request-id)
    (ok request-id)))

(define-private (set-milestone-data 
  (data {request-id: uint, descriptions: (list 5 (string-ascii 80)), amounts: (list 5 uint), index: uint})
  (acc bool))
  (let (
    (desc (element-at (get descriptions data) (get index data)))
    (amt (element-at (get amounts data) (get index data)))
  )
    (if (and (is-some desc) (is-some amt))
      (begin
        (map-set milestones {request-id: (get request-id data), milestone-index: (get index data)}
          {
            description: (unwrap-panic desc),
            amount: (unwrap-panic amt),
            verified: false,
            verified-by: none,
            verified-at: none
          })
        true)
      acc)))

(define-public (verify-milestone (request-id uint))
  (let (
    (sender tx-sender)
    (request-data (unwrap! (map-get? milestone-requests request-id) ERR_REQUEST_NOT_FOUND))
    (next-milestone-index (get completed-milestones request-data))
    (milestone-data (unwrap! (map-get? milestones {request-id: request-id, milestone-index: next-milestone-index}) ERR_MILESTONE_NOT_FOUND))
  )
    (asserts! (is-farmer sender) ERR_NOT_FARMER)
    (asserts! (get active request-data) ERR_REQUEST_NOT_ACTIVE)
    (asserts! (not (get verified milestone-data)) ERR_MILESTONE_ALREADY_VERIFIED)
    (asserts! (>= (var-get total-treasury) (get amount milestone-data)) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? (get amount milestone-data) tx-sender (get farmer request-data))))
    
    (var-set total-treasury (- (var-get total-treasury) (get amount milestone-data)))
    
    (map-set milestones {request-id: request-id, milestone-index: next-milestone-index}
      (merge milestone-data {
        verified: true,
        verified-by: (some sender),
        verified-at: (some stacks-block-height)
      }))
    
    (let ((new-completed (+ next-milestone-index u1)))
      (map-set milestone-requests request-id
        (merge request-data {
          completed-milestones: new-completed,
          active: (< new-completed (get total-milestones request-data))
        })))
    
    (ok true)))