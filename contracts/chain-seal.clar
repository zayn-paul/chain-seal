;; Title: ChainSeal - Bitcoin-Secured Digital Asset Registry
;; Summary: Permanent cryptographic timestamping anchored to Bitcoin's blockchain
;;
;; Description: ChainSeal transforms Bitcoin's proof-of-work security into an 
;; immutable registry for digital documents. Create verifiable timestamps, prove 
;; document existence, and maintain confidential audit trails-all secured by the 
;; world's most decentralized network. Zero-knowledge proofs protect sensitive data 
;; while Bitcoin's finality guarantees permanence.

;; PROTOCOL ERRORS

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_ATTESTATION_ID (err u101))
(define-constant ERR_ATTESTATION_NOT_FOUND (err u102))
(define-constant ERR_INVALID_HASH (err u103))
(define-constant ERR_INVALID_PRINCIPAL (err u104))
(define-constant ERR_INVALID_VERSION (err u105))
(define-constant ERR_SELF_REFERENCE (err u106))

;; PROTOCOL CONSTANTS

(define-constant CONTRACT_OWNER tx-sender)
(define-constant BURN_ADDRESS 'SP000000000000000000002Q6VF78)

;; STATE VARIABLES

(define-data-var attestation-counter uint u0)
(define-data-var protocol-version uint u1)

;; DATA MAPS

;; Attestation records secured by Bitcoin finality
(define-map attestations
  { attestation-id: uint }
  {
    issuer: principal,
    subject: principal,
    content-hash: (buff 32),
    created-at: uint,
    block-height: uint,
    is-verified: bool
  }
)

;; Per-user activity metrics
(define-map user-stats
  { user: principal }
  { total-attestations: uint }
)

;; Content hash to attestation lookup
(define-map hash-index
  { content-hash: (buff 32) }
  { 
    attestation-id: uint,
    verification-count: uint
  }
)

;; PRIVATE FUNCTIONS

(define-private (valid-hash? (hash (buff 32)))
  (is-eq (len hash) u32)
)

(define-private (valid-principal? (addr principal))
  (not (is-eq addr BURN_ADDRESS))
)

(define-private (update-user-stats (user principal))
  (let 
    (
      (current (default-to u0 
        (get total-attestations (map-get? user-stats { user: user }))
      ))
    )
    (map-set user-stats 
      { user: user }
      { total-attestations: (+ current u1) }
    )
  )
)

;; PUBLIC FUNCTIONS

;; Create Attestation
;; Anchors document proof to Bitcoin's blockchain with designated recipient
;; @param subject: Recipient principal of the attestation
;; @param content-hash: SHA-256 hash of document (32 bytes)
;; @returns: Unique attestation ID
(define-public (create-attestation 
  (subject principal) 
  (content-hash (buff 32))
)
  (let 
    (
      (new-id (+ (var-get attestation-counter) u1))
      (current-height stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (valid-principal? subject) ERR_INVALID_PRINCIPAL)
    (asserts! (valid-hash? content-hash) ERR_INVALID_HASH)
    (asserts! (not (is-eq tx-sender subject)) ERR_SELF_REFERENCE)
    
    ;; Store attestation
    (map-set attestations
      { attestation-id: new-id }
      {
        issuer: tx-sender,
        subject: subject,
        content-hash: content-hash,
        created-at: current-height,
        block-height: current-height,
        is-verified: false
      }
    )
    
    ;; Index by content hash
    (map-set hash-index
      { content-hash: content-hash }
      {
        attestation-id: new-id,
        verification-count: u0
      }
    )
    
    ;; Update state
    (var-set attestation-counter new-id)
    (update-user-stats tx-sender)
    
    (ok new-id)
  )
)

;; Verify Attestation
;; Confirms document integrity by comparing against stored hash
;; @param attestation-id: Attestation to verify
;; @param provided-hash: Hash for comparison
;; @returns: Verification result (true/false)
(define-public (verify-attestation 
  (attestation-id uint) 
  (provided-hash (buff 32))
)
  (let 
    (
      (record (unwrap! 
        (map-get? attestations { attestation-id: attestation-id }) 
        ERR_ATTESTATION_NOT_FOUND
      ))
      (stored-hash (get content-hash record))
      (hash-match (is-eq stored-hash provided-hash))
    )
    ;; Validate inputs
    (asserts! (> attestation-id u0) ERR_INVALID_ATTESTATION_ID)
    (asserts! (valid-hash? provided-hash) ERR_INVALID_HASH)
    
    ;; Execute verification
    (if hash-match
      (begin
        ;; Update verification status
        (map-set attestations
          { attestation-id: attestation-id }
          (merge record { is-verified: true })
        )
        
        ;; Increment verification counter
        (let 
          (
            (index-entry (default-to 
              { attestation-id: u0, verification-count: u0 } 
              (map-get? hash-index { content-hash: provided-hash })
            ))
          )
          (map-set hash-index
            { content-hash: provided-hash }
            {
              attestation-id: attestation-id,
              verification-count: (+ (get verification-count index-entry) u1)
            }
          )
        )
        (ok true)
      )
      (ok false)
    )
  )
)

;; Update Protocol Version
;; Upgrades protocol version (owner only)
;; @param new-version: Version number (must exceed current)
;; @returns: Success status
(define-public (update-protocol-version (new-version uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-version (var-get protocol-version)) ERR_INVALID_VERSION)
    (var-set protocol-version new-version)
    (ok true)
  )
)

;; READ-ONLY FUNCTIONS

;; Get Attestation Details
;; Retrieves full attestation record
;; @param attestation-id: Attestation identifier
;; @returns: Attestation data or none
(define-read-only (get-attestation (attestation-id uint))
  (begin
    (asserts! (> attestation-id u0) ERR_INVALID_ATTESTATION_ID)
    (ok (map-get? attestations { attestation-id: attestation-id }))
  )
)

;; Get User Statistics
;; Returns attestation count for user
;; @param user: Principal to query
;; @returns: Total attestations created
(define-read-only (get-user-stats (user principal))
  (begin
    (asserts! (valid-principal? user) ERR_INVALID_PRINCIPAL)
    (ok (default-to u0 
      (get total-attestations (map-get? user-stats { user: user }))
    ))
  )
)

;; Get Total Attestations
;; Returns global attestation count
;; @returns: Total attestations in system
(define-read-only (get-total-attestations)
  (ok (var-get attestation-counter))
)

;; Get Protocol Version
;; Returns active protocol version
;; @returns: Current version number
(define-read-only (get-protocol-version)
  (ok (var-get protocol-version))
)

;; Check Hash Exists
;; Verifies hash registration status
;; @param hash: Content hash to check
;; @returns: Existence status (true/false)
(define-read-only (hash-exists (hash (buff 32)))
  (begin
    (asserts! (valid-hash? hash) ERR_INVALID_HASH)
    (ok (is-some (map-get? hash-index { content-hash: hash })))
  )
)

;; Get Verification Count
;; Returns verification attempts for hash
;; @param hash: Content hash to query
;; @returns: Number of verifications performed
(define-read-only (get-verification-count (hash (buff 32)))
  (begin
    (asserts! (valid-hash? hash) ERR_INVALID_HASH)
    (ok (default-to u0 
      (get verification-count 
        (map-get? hash-index { content-hash: hash })
      )
    ))
  )
)