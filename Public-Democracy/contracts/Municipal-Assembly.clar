;; Community Infrastructure Governance System Contract
;; A decentralized governance platform for community-driven infrastructure project 
;; decision-making. Enables transparent proposal creation, stake-weighted voting,
;; and secure fund management for local infrastructure initiatives.

;; Authorization and access control error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u112))

;; Project management error constants
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PROPOSAL-STATE (err u102))
(define-constant ERR-PROPOSAL-ALREADY-COMPLETED (err u110))

;; Voting process error constants
(define-constant ERR-VOTING-WINDOW-CLOSED (err u103))
(define-constant ERR-VOTING-STILL-ACTIVE (err u104))
(define-constant ERR-DUPLICATE-VOTE-ATTEMPT (err u105))
(define-constant ERR-INVALID-VOTING-DURATION (err u109))
(define-constant ERR-MINIMUM-QUORUM-NOT-REACHED (err u111))
(define-constant ERR-VOTER-NOT-ELIGIBLE (err u108))

;; Financial transaction error constants
(define-constant ERR-INSUFFICIENT-BALANCE (err u106))
(define-constant ERR-INVALID-TRANSFER-AMOUNT (err u107))

;; Input validation error constants
(define-constant ERR-STRING-LENGTH-INVALID (err u113))

;; Proposal lifecycle state identifiers
(define-constant PROPOSAL-STATE-DRAFT u0)
(define-constant PROPOSAL-STATE-ACTIVE-VOTING u1)
(define-constant PROPOSAL-STATE-PASSED u2)
(define-constant PROPOSAL-STATE-FAILED u3)
(define-constant PROPOSAL-STATE-IMPLEMENTED u4)

;; Voting period configuration in blocks
(define-constant MINIMUM-VOTING-BLOCKS u144)
(define-constant MAXIMUM-VOTING-BLOCKS u1008)

;; Financial configuration constants
(define-constant MINIMUM-PROPOSAL-BUDGET u1000000)
(define-constant REQUIRED-QUORUM-PERCENT u20)

;; Text field validation limits
(define-constant PROPOSAL-TITLE-MIN-LENGTH u5)
(define-constant PROPOSAL-TITLE-MAX-LENGTH u100)
(define-constant PROPOSAL-DESCRIPTION-MIN-LENGTH u10)
(define-constant PROPOSAL-DESCRIPTION-MAX-LENGTH u500)

;; Contract state variables
(define-data-var governance-contract-owner principal tx-sender)
(define-data-var proposal-counter uint u1)
(define-data-var registered-voter-count uint u0)
(define-data-var voter-minimum-stake-requirement uint u1000000)

;; Administrator privilege registry
(define-map governance-admin-registry principal bool)

;; Proposal storage with comprehensive metadata
(define-map community-proposal-registry
  uint
  {
    proposal-creator: principal,
    proposal-title: (string-ascii 100),
    proposal-description: (string-ascii 500),
    requested-budget: uint,
    vote-start-block: uint,
    vote-end-block: uint,
    affirmative-votes: uint,
    negative-votes: uint,
    unique-voter-count: uint,
    current-state: uint,
    creation-block-height: uint
  }
)

;; Vote record tracking to prevent double voting
(define-map individual-vote-records
  {proposal-identifier: uint, voter-address: principal}
  {vote-direction: bool, vote-timestamp: uint}
)

;; Voter registration and stake tracking
(define-map registered-voter-registry
  principal
  {
    staked-amount: uint,
    registration-block: uint,
    active-status: bool
  }
)

;; Proposal funding contributions tracker
(define-map proposal-contribution-ledger
  {proposal-identifier: uint, contributor-address: principal}
  uint
)

;; Approved fund recipient whitelist
(define-map approved-recipient-registry principal bool)

;; Validates caller is the contract owner
(define-private (validate-contract-owner)
  (is-eq tx-sender (var-get governance-contract-owner))
)

;; Validates caller has administrator privileges
(define-private (validate-admin-rights)
  (or 
    (validate-contract-owner) 
    (default-to false (map-get? governance-admin-registry tx-sender))
  )
)

;; Returns current blockchain block height
(define-private (fetch-current-block-height)
  block-height
)

;; Validates voter eligibility based on stake and status
(define-private (check-voter-eligibility (voter-address principal))
  (match (map-get? registered-voter-registry voter-address)
    voter-record (and 
      (get active-status voter-record)
      (>= (get staked-amount voter-record) (var-get voter-minimum-stake-requirement))
    )
    false
  )
)

;; Calculates minimum votes required for valid quorum
(define-private (compute-quorum-threshold)
  (/ (* (var-get registered-voter-count) REQUIRED-QUORUM-PERCENT) u100)
)

;; Validates string length within specified bounds
(define-private (validate-text-length (text-input (string-ascii 500)) (min-length uint) (max-length uint))
  (let ((current-length (len text-input)))
    (and (>= current-length min-length) (<= current-length max-length))
  )
)

;; Validates proposal title meets length requirements
(define-private (validate-proposal-title (title-text (string-ascii 100)))
  (validate-text-length title-text PROPOSAL-TITLE-MIN-LENGTH PROPOSAL-TITLE-MAX-LENGTH)
)

;; Validates proposal description meets length requirements
(define-private (validate-proposal-description (description-text (string-ascii 500)))
  (validate-text-length description-text PROPOSAL-DESCRIPTION-MIN-LENGTH PROPOSAL-DESCRIPTION-MAX-LENGTH)
)

;; Validates principal address is legitimate and not zero address
(define-private (validate-principal-address (address principal))
  (not (is-eq address 'SP000000000000000000002Q6VF78))
)

;; Grants administrator privileges to specified principal
(define-public (grant-admin-privileges (admin-address principal))
  (begin
    (asserts! (validate-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address admin-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-set governance-admin-registry admin-address true)
    (ok true)
  )
)

;; Revokes administrator privileges from specified principal
(define-public (revoke-admin-privileges (admin-address principal))
  (begin
    (asserts! (validate-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address admin-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete governance-admin-registry admin-address)
    (ok true)
  )
)

;; Adds principal to approved fund recipient whitelist
(define-public (whitelist-fund-recipient (recipient-address principal))
  (begin
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address recipient-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-set approved-recipient-registry recipient-address true)
    (ok true)
  )
)

;; Removes principal from approved fund recipient whitelist
(define-public (remove-whitelisted-recipient (recipient-address principal))
  (begin
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address recipient-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete approved-recipient-registry recipient-address)
    (ok true)
  )
)

;; Registers new voter with required stake
(define-public (register-voter-account (stake-deposit uint))
  (begin
    (asserts! (>= stake-deposit (var-get voter-minimum-stake-requirement)) ERR-INSUFFICIENT-BALANCE)
    (try! (stx-transfer? stake-deposit tx-sender (as-contract tx-sender)))
    (map-set registered-voter-registry tx-sender {
      staked-amount: stake-deposit,
      registration-block: (fetch-current-block-height),
      active-status: true
    })
    (var-set registered-voter-count (+ (var-get registered-voter-count) u1))
    (ok true)
  )
)

;; Allows registered voter to increase staked amount
(define-public (add-additional-stake (additional-amount uint))
  (let ((current-voter-data (unwrap! (map-get? registered-voter-registry tx-sender) ERR-VOTER-NOT-ELIGIBLE)))
    (asserts! (> additional-amount u0) ERR-INVALID-TRANSFER-AMOUNT)
    (try! (stx-transfer? additional-amount tx-sender (as-contract tx-sender)))
    (map-set registered-voter-registry tx-sender 
      (merge current-voter-data {staked-amount: (+ (get staked-amount current-voter-data) additional-amount)})
    )
    (ok true)
  )
)

;; Deactivates voter eligibility status
(define-public (suspend-voter-account (voter-address principal))
  (begin
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address voter-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (match (map-get? registered-voter-registry voter-address)
      existing-voter-data (begin
        (asserts! (get active-status existing-voter-data) ERR-VOTER-NOT-ELIGIBLE)
        (map-set registered-voter-registry voter-address (merge existing-voter-data {active-status: false}))
        (var-set registered-voter-count (- (var-get registered-voter-count) u1))
        (ok true)
      )
      ERR-VOTER-NOT-ELIGIBLE
    )
  )
)

;; Creates new infrastructure proposal for community review
(define-public (submit-infrastructure-proposal 
  (proposal-title (string-ascii 100)) 
  (proposal-description (string-ascii 500)) 
  (budget-amount uint)
  (voting-duration uint)
)
  (let (
    (new-proposal-id (var-get proposal-counter))
    (current-block-height (fetch-current-block-height))
  )
    (asserts! (check-voter-eligibility tx-sender) ERR-VOTER-NOT-ELIGIBLE)
    (asserts! (>= budget-amount MINIMUM-PROPOSAL-BUDGET) ERR-INVALID-TRANSFER-AMOUNT)
    (asserts! 
      (and (>= voting-duration MINIMUM-VOTING-BLOCKS) (<= voting-duration MAXIMUM-VOTING-BLOCKS)) 
      ERR-INVALID-VOTING-DURATION
    )
    (asserts! (validate-proposal-title proposal-title) ERR-STRING-LENGTH-INVALID)
    (asserts! (validate-proposal-description proposal-description) ERR-STRING-LENGTH-INVALID)
    
    (map-set community-proposal-registry new-proposal-id {
      proposal-creator: tx-sender,
      proposal-title: proposal-title,
      proposal-description: proposal-description,
      requested-budget: budget-amount,
      vote-start-block: u0,
      vote-end-block: u0,
      affirmative-votes: u0,
      negative-votes: u0,
      unique-voter-count: u0,
      current-state: PROPOSAL-STATE-DRAFT,
      creation-block-height: current-block-height
    })
    
    (var-set proposal-counter (+ new-proposal-id u1))
    (ok new-proposal-id)
  )
)

;; Activates voting period for draft proposal
(define-public (activate-proposal-voting (proposal-id uint) (voting-duration uint))
  (let (
    (proposal-data (unwrap! (map-get? community-proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (current-block-height (fetch-current-block-height))
  )
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-state proposal-data) PROPOSAL-STATE-DRAFT) ERR-INVALID-PROPOSAL-STATE)
    (asserts! 
      (and (>= voting-duration MINIMUM-VOTING-BLOCKS) (<= voting-duration MAXIMUM-VOTING-BLOCKS)) 
      ERR-INVALID-VOTING-DURATION
    )
    
    (map-set community-proposal-registry proposal-id 
      (merge proposal-data {
        vote-start-block: current-block-height,
        vote-end-block: (+ current-block-height voting-duration),
        current-state: PROPOSAL-STATE-ACTIVE-VOTING
      })
    )
    (ok true)
  )
)

;; Records voter's decision on active proposal
(define-public (submit-proposal-vote (proposal-id uint) (vote-in-favor bool))
  (let (
    (proposal-data (unwrap! (map-get? community-proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (current-block-height (fetch-current-block-height))
    (vote-record-key {proposal-identifier: proposal-id, voter-address: tx-sender})
  )
    (asserts! (check-voter-eligibility tx-sender) ERR-VOTER-NOT-ELIGIBLE)
    (asserts! (is-eq (get current-state proposal-data) PROPOSAL-STATE-ACTIVE-VOTING) ERR-INVALID-PROPOSAL-STATE)
    (asserts! (<= current-block-height (get vote-end-block proposal-data)) ERR-VOTING-WINDOW-CLOSED)
    (asserts! (>= current-block-height (get vote-start-block proposal-data)) ERR-VOTING-WINDOW-CLOSED)
    (asserts! (is-none (map-get? individual-vote-records vote-record-key)) ERR-DUPLICATE-VOTE-ATTEMPT)
    
    (map-set individual-vote-records vote-record-key {
      vote-direction: vote-in-favor,
      vote-timestamp: current-block-height
    })
    
    (if vote-in-favor
      (map-set community-proposal-registry proposal-id 
        (merge proposal-data {
          affirmative-votes: (+ (get affirmative-votes proposal-data) u1),
          unique-voter-count: (+ (get unique-voter-count proposal-data) u1)
        })
      )
      (map-set community-proposal-registry proposal-id 
        (merge proposal-data {
          negative-votes: (+ (get negative-votes proposal-data) u1),
          unique-voter-count: (+ (get unique-voter-count proposal-data) u1)
        })
      )
    )
    (ok true)
  )
)

;; Finalizes voting and determines proposal outcome
(define-public (finalize-proposal-vote (proposal-id uint))
  (let (
    (proposal-data (unwrap! (map-get? community-proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (current-block-height (fetch-current-block-height))
    (minimum-quorum (compute-quorum-threshold))
  )
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-state proposal-data) PROPOSAL-STATE-ACTIVE-VOTING) ERR-INVALID-PROPOSAL-STATE)
    (asserts! (> current-block-height (get vote-end-block proposal-data)) ERR-VOTING-STILL-ACTIVE)
    (asserts! (>= (get unique-voter-count proposal-data) minimum-quorum) ERR-MINIMUM-QUORUM-NOT-REACHED)
    
    (let (
      (final-state (if (> (get affirmative-votes proposal-data) (get negative-votes proposal-data))
        PROPOSAL-STATE-PASSED
        PROPOSAL-STATE-FAILED
      ))
    )
      (map-set community-proposal-registry proposal-id (merge proposal-data {current-state: final-state}))
      (ok final-state)
    )
  )
)

;; Accepts financial contributions for approved proposals
(define-public (contribute-to-proposal (proposal-id uint) (contribution-amount uint))
  (let (
    (proposal-data (unwrap! (map-get? community-proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (contribution-key {proposal-identifier: proposal-id, contributor-address: tx-sender})
  )
    (asserts! (is-eq (get current-state proposal-data) PROPOSAL-STATE-PASSED) ERR-INVALID-PROPOSAL-STATE)
    (asserts! (> contribution-amount u0) ERR-INVALID-TRANSFER-AMOUNT)
    
    (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
    
    (match (map-get? proposal-contribution-ledger contribution-key)
      existing-contribution 
        (map-set proposal-contribution-ledger contribution-key (+ existing-contribution contribution-amount))
      (map-set proposal-contribution-ledger contribution-key contribution-amount)
    )
    (ok true)
  )
)

;; Executes approved proposal by disbursing funds to recipient
(define-public (disburse-proposal-funds (proposal-id uint) (recipient-address principal))
  (let (
    (proposal-data (unwrap! (map-get? community-proposal-registry proposal-id) ERR-PROPOSAL-NOT-FOUND))
  )
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address recipient-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (default-to false (map-get? approved-recipient-registry recipient-address)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-state proposal-data) PROPOSAL-STATE-PASSED) ERR-INVALID-PROPOSAL-STATE)
    
    (try! (as-contract (stx-transfer? (get requested-budget proposal-data) tx-sender recipient-address)))
    
    (map-set community-proposal-registry proposal-id (merge proposal-data {current-state: PROPOSAL-STATE-IMPLEMENTED}))
    (ok true)
  )
)

;; Retrieves complete proposal information by ID
(define-read-only (fetch-proposal-details (proposal-id uint))
  (map-get? community-proposal-registry proposal-id)
)

;; Retrieves voter's decision for specific proposal
(define-read-only (fetch-vote-record (proposal-id uint) (voter-address principal))
  (map-get? individual-vote-records {proposal-identifier: proposal-id, voter-address: voter-address})
)

;; Retrieves voter registration and stake information
(define-read-only (fetch-voter-info (voter-address principal))
  (map-get? registered-voter-registry voter-address)
)

;; Retrieves contribution amount for specific proposal
(define-read-only (fetch-contribution-total (proposal-id uint) (contributor-address principal))
  (default-to u0 (map-get? proposal-contribution-ledger {proposal-identifier: proposal-id, contributor-address: contributor-address}))
)

;; Checks if principal has administrator privileges
(define-read-only (check-admin-status (principal-address principal))
  (or 
    (is-eq principal-address (var-get governance-contract-owner)) 
    (default-to false (map-get? governance-admin-registry principal-address))
  )
)

;; Checks if recipient is whitelisted for fund disbursement
(define-read-only (check-recipient-whitelist-status (recipient-address principal))
  (default-to false (map-get? approved-recipient-registry recipient-address))
)

;; Returns comprehensive governance system statistics
(define-read-only (fetch-governance-metrics)
  {
    total-proposals-created: (- (var-get proposal-counter) u1),
    active-voter-count: (var-get registered-voter-count),
    minimum-stake-amount: (var-get voter-minimum-stake-requirement),
    contract-owner-address: (var-get governance-contract-owner)
  }
)

;; Determines if voting period is currently active for proposal
(define-read-only (check-voting-window-status (proposal-id uint))
  (match (map-get? community-proposal-registry proposal-id)
    proposal-data (let ((current-block-height (fetch-current-block-height)))
      (and 
        (is-eq (get current-state proposal-data) PROPOSAL-STATE-ACTIVE-VOTING)
        (>= current-block-height (get vote-start-block proposal-data))
        (<= current-block-height (get vote-end-block proposal-data))
      )
    )
    false
  )
)

;; Retrieves voting results and quorum status for proposal
(define-read-only (fetch-proposal-vote-summary (proposal-id uint))
  (match (map-get? community-proposal-registry proposal-id)
    proposal-data (some {
      affirmative-votes: (get affirmative-votes proposal-data),
      negative-votes: (get negative-votes proposal-data),
      unique-voter-count: (get unique-voter-count proposal-data),
      quorum-achieved: (>= (get unique-voter-count proposal-data) (compute-quorum-threshold)),
      current-state: (get current-state proposal-data)
    })
    none
  )
)

;; Transfers contract ownership to new principal
(define-public (transfer-ownership (new-owner-address principal))
  (begin
    (asserts! (validate-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address new-owner-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (not (is-eq new-owner-address (var-get governance-contract-owner))) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete governance-admin-registry (var-get governance-contract-owner))
    (map-set governance-admin-registry new-owner-address true)
    (var-set governance-contract-owner new-owner-address)
    (ok true)
  )
)

;; Updates minimum stake requirement for voting eligibility
(define-public (modify-stake-requirement (new-minimum-amount uint))
  (begin
    (asserts! (validate-admin-rights) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> new-minimum-amount u0) ERR-INVALID-TRANSFER-AMOUNT)
    (var-set voter-minimum-stake-requirement new-minimum-amount)
    (ok true)
  )
)