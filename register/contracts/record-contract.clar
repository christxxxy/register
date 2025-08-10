;; ZK-Registry: Public Repository for Zero-Knowledge Proof Verification
;; Open registry where anyone can publish and verify proofs with reputation tracking

;; ==============================================================================
;; CONSTANTS & ERROR CODES
;; ==============================================================================

(define-constant REGISTRY_CURATOR tx-sender)
(define-constant ERR_PERMISSION_DENIED (err u600))
(define-constant ERR_ENTRY_NOT_FOUND (err u601))
(define-constant ERR_INVALID_ENTRY (err u602))
(define-constant ERR_ENTRY_ALREADY_EXISTS (err u603))
(define-constant ERR_INSUFFICIENT_BALANCE (err u604))
(define-constant ERR_CONTRIBUTOR_BANNED (err u605))
(define-constant ERR_UNSUPPORTED_FRAMEWORK (err u606))

;; ==============================================================================
;; DATA VARIABLES
;; ==============================================================================

(define-data-var publication-fee uint u200000) ;; 0.2 STX in microSTX
(define-data-var entry-sequence uint u1)
(define-data-var registry-open bool true)

;; ==============================================================================
;; DATA MAPS
;; ==============================================================================

;; Public registry entries for zk proofs
(define-map registry-entries
  { entry-id: uint }
  {
    publisher: principal,
    framework-type: (string-ascii 20),
    proof-hash: (buff 32),
    public-parameters: (buff 1024),
    verification-key: (buff 512),
    entry-title: (string-ascii 64),
    description: (string-ascii 256),
    verification-count: uint,
    endorsement-score: uint,
    publication-date: uint,
    last-verified: uint,
    is-flagged: bool
  }
)

;; Registry contributors and their reputation
(define-map registry-contributors
  { contributor: principal }
  {
    display-name: (string-ascii 48),
    expertise-tags: (list 8 (string-ascii 20)),
    entries-published: uint,
    verifications-performed: uint,
    reputation-points: uint,
    contribution-score: uint,
    is-verified-contributor: bool,
    is-banned: bool
  }
)

;; Verification records for entries
(define-map entry-verifications
  { entry-id: uint, verifier: principal }
  {
    verification-result: bool,
    verification-notes: (string-ascii 128),
    verification-timestamp: uint,
    verifier-reputation: uint
  }
)

;; Endorsements and ratings for entries
(define-map entry-endorsements
  { entry-id: uint, endorser: principal }
  {
    endorsement-type: uint, ;; 1=useful, 2=innovative, 3=well-documented
    rating-score: uint, ;; 1-10 scale
    endorsement-comment: (string-ascii 128),
    endorsement-date: uint
  }
)

;; Framework type configurations
(define-map zk-frameworks
  { framework: (string-ascii 20) }
  {
    publication-cost: uint,
    verification-reward: uint,
    complexity-level: uint,
    is_supported: bool
  }
)

;; ==============================================================================
;; PRIVATE FUNCTIONS
;; ==============================================================================

(define-private (is-registry-curator)
  (is-eq tx-sender REGISTRY_CURATOR)
)

(define-private (update-contributor-stats (contributor principal) (action (string-ascii 12)))
  (let (
    (current-stats (default-to
      { 
        display-name: "", expertise-tags: (list), entries-published: u0, 
        verifications-performed: u0, reputation-points: u10, contribution-score: u0,
        is-verified-contributor: false, is-banned: false
      }
      (map-get? registry-contributors { contributor: contributor })
    ))
  )
    (map-set registry-contributors
      { contributor: contributor }
      (merge current-stats {
        entries-published: (if (is-eq action "publish") 
          (+ (get entries-published current-stats) u1)
          (get entries-published current-stats)
        ),
        verifications-performed: (if (is-eq action "verify")
          (+ (get verifications-performed current-stats) u1)
          (get verifications-performed current-stats)
        ),
        reputation-points: (if (is-eq action "verify")
          (+ (get reputation-points current-stats) u2)
          (if (is-eq action "publish")
            (+ (get reputation-points current-stats) u1)
            (get reputation-points current-stats)
          )
        ),
        contribution-score: (+ (get contribution-score current-stats) u1)
      })
    )
  )
)

(define-private (is-supported-framework (framework (string-ascii 20)))
  (is-some (map-get? zk-frameworks { framework: framework }))
)

;; ==============================================================================
;; PUBLIC FUNCTIONS - REGISTRY SETUP
;; ==============================================================================

(define-public (initialize-registry)
  (begin
    (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
    ;; Register popular zk frameworks
    (try! (add-framework "circom" u150000 u50000 u5))
    (try! (add-framework "arkworks" u200000 u60000 u7))
    (try! (add-framework "bellman" u180000 u55000 u6))
    (try! (add-framework "noir" u160000 u52000 u5))
    (try! (add-framework "risc-zero" u220000 u65000 u8))
    (ok true)
  )
)

(define-public (add-framework 
  (framework (string-ascii 20))
  (publication-cost uint)
  (verification-reward uint)
  (complexity-level uint)
)
  (begin
    (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
    (map-set zk-frameworks
      { framework: framework }
      {
        publication-cost: publication-cost,
        verification-reward: verification-reward,
        complexity-level: complexity-level,
        is_supported: true
      }
    )
    (ok true)
  )
)

(define-public (register-as-contributor 
  (display-name (string-ascii 48))
  (expertise-tags (list 8 (string-ascii 20)))
)
  (begin
    (map-set registry-contributors
      { contributor: tx-sender }
      {
        display-name: display-name,
        expertise-tags: expertise-tags,
        entries-published: u0,
        verifications-performed: u0,
        reputation-points: u10, ;; Starting reputation
        contribution-score: u0,
        is-verified-contributor: false,
        is-banned: false
      }
    )
    (ok true)
  )
)

;; ==============================================================================
;; PUBLIC FUNCTIONS - REGISTRY OPERATIONS
;; ==============================================================================

(define-public (publish-proof-entry
  (framework-type (string-ascii 20))
  (proof-hash (buff 32))
  (public-parameters (buff 1024))
  (verification-key (buff 512))
  (entry-title (string-ascii 64))
  (description (string-ascii 256))
)
  (let (
    (entry-id (var-get entry-sequence))
    (framework-config (unwrap! (map-get? zk-frameworks { framework: framework-type }) ERR_UNSUPPORTED_FRAMEWORK))
    (required-fee (get publication-cost framework-config))
    (contributor-data (map-get? registry-contributors { contributor: tx-sender }))
  )
    (begin
      (asserts! (var-get registry-open) ERR_PERMISSION_DENIED)
      (asserts! (>= (stx-get-balance tx-sender) required-fee) ERR_INSUFFICIENT_BALANCE)
      
      ;; Check if contributor is banned
      (match contributor-data
        data (asserts! (not (get is-banned data)) ERR_CONTRIBUTOR_BANNED)
        true ;; Allow new contributors
      )
      
      ;; Collect publication fee
      (try! (stx-transfer? required-fee tx-sender (as-contract tx-sender)))
      
      ;; Create registry entry
      (map-set registry-entries
        { entry-id: entry-id }
        {
          publisher: tx-sender,
          framework-type: framework-type,
          proof-hash: proof-hash,
          public-parameters: public-parameters,
          verification-key: verification-key,
          entry-title: entry-title,
          description: description,
          verification-count: u0,
          endorsement-score: u0,
          publication-date: block-height,
          last-verified: u0,
          is-flagged: false
        }
      )
      
      ;; Update counters and stats
      (var-set entry-sequence (+ entry-id u1))
      (update-contributor-stats tx-sender "publish")
      
      (ok entry-id)
    )
  )
)

(define-public (verify-registry-entry 
  (entry-id uint)
  (verification-result bool)
  (verification-notes (string-ascii 128))
)
  (let (
    (entry-data (unwrap! (map-get? registry-entries { entry-id: entry-id }) ERR_ENTRY_NOT_FOUND))
    (contributor-data (map-get? registry-contributors { contributor: tx-sender }))
    (verifier-reputation (match contributor-data
      data (get reputation-points data)
      u10 ;; Default reputation for new verifiers
    ))
  )
    (begin
      (asserts! (not (get is-flagged entry-data)) ERR_INVALID_ENTRY)
      
      ;; Check if contributor is banned
      (match contributor-data
        data (asserts! (not (get is-banned data)) ERR_CONTRIBUTOR_BANNED)
        true ;; Allow new contributors to verify
      )
      
      ;; Check if already verified by this user
      (asserts! (is-none (map-get? entry-verifications { entry-id: entry-id, verifier: tx-sender })) ERR_ENTRY_ALREADY_EXISTS)
      
      ;; Record verification
      (map-set entry-verifications
        { entry-id: entry-id, verifier: tx-sender }
        {
          verification-result: verification-result,
          verification-notes: verification-notes,
          verification-timestamp: block-height,
          verifier-reputation: verifier-reputation
        }
      )
      
      ;; Update entry verification count
      (map-set registry-entries
        { entry-id: entry-id }
        (merge entry-data {
          verification-count: (+ (get verification-count entry-data) u1),
          last-verified: block-height
        })
      )
      
      ;; Update verifier stats
      (update-contributor-stats tx-sender "verify")
      
      (ok true)
    )
  )
)

(define-public (endorse-entry 
  (entry-id uint)
  (endorsement-type uint)
  (rating-score uint)
  (endorsement-comment (string-ascii 128))
)
  (let (
    (entry-data (unwrap! (map-get? registry-entries { entry-id: entry-id }) ERR_ENTRY_NOT_FOUND))
  )
    (begin
      (asserts! (not (get is-flagged entry-data)) ERR_INVALID_ENTRY)
      (asserts! (<= endorsement-type u3) ERR_INVALID_ENTRY)
      (asserts! (and (>= rating-score u1) (<= rating-score u10)) ERR_INVALID_ENTRY)
      
      ;; Check if already endorsed by this user
      (asserts! (is-none (map-get? entry-endorsements { entry-id: entry-id, endorser: tx-sender })) ERR_ENTRY_ALREADY_EXISTS)
      
      ;; Record endorsement
      (map-set entry-endorsements
        { entry-id: entry-id, endorser: tx-sender }
        {
          endorsement-type: endorsement-type,
          rating-score: rating-score,
          endorsement-comment: endorsement-comment,
          endorsement-date: block-height
        }
      )
      
      ;; Update entry endorsement score
      (map-set registry-entries
        { entry-id: entry-id }
        (merge entry-data {
          endorsement-score: (+ (get endorsement-score entry-data) rating-score)
        })
      )
      
      (ok true)
    )
  )
)

(define-public (batch-verify-entries 
  (entry-ids (list 20 uint))
  (verification-results (list 20 bool))
  (notes (string-ascii 128))
)
  (begin
    (asserts! (is-eq (len entry-ids) (len verification-results)) ERR_INVALID_ENTRY)
    (ok (map verify-single-entry entry-ids verification-results))
  )
)

(define-private (verify-single-entry (entry-id uint) (result bool))
  (match (verify-registry-entry entry-id result "Batch verification")
    success true
    error false
  )
)

;; ==============================================================================
;; QUERY FUNCTIONS
;; ==============================================================================

(define-read-only (get-registry-entry (entry-id uint))
  (map-get? registry-entries { entry-id: entry-id })
)

(define-read-only (get-contributor-profile (contributor principal))
  (map-get? registry-contributors { contributor: contributor })
)

(define-read-only (get-verification-record (entry-id uint) (verifier principal))
  (map-get? entry-verifications { entry-id: entry-id, verifier: verifier })
)

(define-read-only (get-endorsement-record (entry-id uint) (endorser principal))
  (map-get? entry-endorsements { entry-id: entry-id, endorser: endorser })
)

(define-read-only (get-framework-info (framework (string-ascii 20)))
  (map-get? zk-frameworks { framework: framework })
)

(define-read-only (get-publication-fee)
  (var-get publication-fee)
)

(define-read-only (get-next-entry-id)
  (var-get entry-sequence)
)

(define-read-only (is-entry-verified (entry-id uint))
  (match (map-get? registry-entries { entry-id: entry-id })
    entry-data (> (get verification-count entry-data) u0)
    false
  )
)

;; ==============================================================================
;; UTILITY FUNCTIONS
;; ==============================================================================

(define-public (flag-entry (entry-id uint))
  (let (
    (entry-data (unwrap! (map-get? registry-entries { entry-id: entry-id }) ERR_ENTRY_NOT_FOUND))
    (contributor-data (unwrap! (map-get? registry-contributors { contributor: tx-sender }) ERR_CONTRIBUTOR_BANNED))
  )
    (begin
      (asserts! (get is-verified-contributor contributor-data) ERR_PERMISSION_DENIED)
      (asserts! (>= (get reputation-points contributor-data) u50) ERR_PERMISSION_DENIED)
      
      ;; Flag entry for review
      (map-set registry-entries
        { entry-id: entry-id }
        (merge entry-data { is-flagged: true })
      )
      
      (ok true)
    )
  )
)

(define-public (update-entry-description 
  (entry-id uint)
  (new-description (string-ascii 256))
)
  (let (
    (entry-data (unwrap! (map-get? registry-entries { entry-id: entry-id }) ERR_ENTRY_NOT_FOUND))
  )
    (begin
      (asserts! (is-eq tx-sender (get publisher entry-data)) ERR_PERMISSION_DENIED)
      (asserts! (not (get is-flagged entry-data)) ERR_INVALID_ENTRY)
      
      ;; Update description
      (map-set registry-entries
        { entry-id: entry-id }
        (merge entry-data { description: new-description })
      )
      
      (ok true)
    )
  )
)

(define-public (claim-verification-reward (entry-id uint))
  (let (
    (entry-data (unwrap! (map-get? registry-entries { entry-id: entry-id }) ERR_ENTRY_NOT_FOUND))
    (verification-record (unwrap! (map-get? entry-verifications { entry-id: entry-id, verifier: tx-sender }) ERR_ENTRY_NOT_FOUND))
    (framework-config (unwrap! (map-get? zk-frameworks { framework: (get framework-type entry-data) }) ERR_UNSUPPORTED_FRAMEWORK))
    (reward-amount (get verification-reward framework-config))
  )
    (begin
      (asserts! (get verification-result verification-record) ERR_INVALID_ENTRY)
      (asserts! (>= (get verification-count entry-data) u3) ERR_INVALID_ENTRY) ;; Require multiple verifications
      
      ;; Pay verification reward
      (try! (as-contract (stx-transfer? reward-amount tx-sender tx-sender)))
      
      (ok true)
    )
  )
)

;; ==============================================================================
;; ADMIN FUNCTIONS
;; ==============================================================================

(define-public (set-publication-fee (new-fee uint))
  (begin
    (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
    (var-set publication-fee new-fee)
    (ok true)
  )
)

(define-public (verify-contributor (contributor principal))
  (let (
    (contributor-data (unwrap! (map-get? registry-contributors { contributor: contributor }) ERR_ENTRY_NOT_FOUND))
  )
    (begin
      (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
      
      ;; Mark contributor as verified
      (map-set registry-contributors
        { contributor: contributor }
        (merge contributor-data { is-verified-contributor: true })
      )
      
      (ok true)
    )
  )
)

(define-public (ban-contributor (contributor principal))
  (let (
    (contributor-data (unwrap! (map-get? registry-contributors { contributor: contributor }) ERR_ENTRY_NOT_FOUND))
  )
    (begin
      (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
      
      ;; Ban contributor
      (map-set registry-contributors
        { contributor: contributor }
        (merge contributor-data { is-banned: true })
      )
      
      (ok true)
    )
  )
)

(define-public (close-registry)
  (begin
    (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
    (var-set registry-open false)
    (ok true)
  )
)

(define-public (reopen-registry)
  (begin
    (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
    (var-set registry-open true)
    (ok true)
  )
)

(define-public (withdraw-registry-funds (amount uint))
  (begin
    (asserts! (is-registry-curator) ERR_PERMISSION_DENIED)
    (try! (as-contract (stx-transfer? amount tx-sender REGISTRY_CURATOR)))
    (ok true)
  )
)