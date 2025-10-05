;; IP Registry: Decentralized Intellectual Property Protection System Contract
;; A blockchain-based registry enabling creators to establish timestamped proof of creation
;; through cryptographic hashing. Supports registration, ownership transfers, metadata management,
;; and hash-based verification of intellectual property assets.

;; Error constants for validation and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1000))
(define-constant ERR-INVALID-HASH-LENGTH (err u1001))
(define-constant ERR-EMPTY-HASH-VALUE (err u1002))
(define-constant ERR-DUPLICATE-HASH-ENTRY (err u1003))
(define-constant ERR-IP-RECORD-NOT-FOUND (err u1004))
(define-constant ERR-INVALID-IP-IDENTIFIER (err u1005))
(define-constant ERR-IP-ID-EXCEEDS-RANGE (err u1006))
(define-constant ERR-NOT-ADMINISTRATOR (err u1007))
(define-constant ERR-REGISTRATION-REVOKED (err u1008))
(define-constant ERR-ARRAY-LENGTH-MISMATCH (err u1009))
(define-constant ERR-BATCH-LIMIT-EXCEEDED (err u1010))
(define-constant ERR-REGISTRATION-FAILED (err u1011))
(define-constant ERR-INVALID-PRINCIPAL (err u1012))
(define-constant ERR-INVALID-FEE (err u1013))
(define-constant ERR-EMPTY-METADATA (err u1014))
(define-constant ERR-MAX-FEE-EXCEEDED (err u1015))

;; Maximum registration fee limit to prevent configuration errors
(define-constant max-registration-fee u1000000000)

;; Contract owner with administrative privileges
(define-data-var administrator-address principal tx-sender)

;; Counter for generating sequential IP asset identifiers
(define-data-var total-registered-assets uint u0)

;; Fee charged for each IP registration in microSTX
(define-data-var asset-registration-fee uint u1000000)

;; Primary storage for intellectual property asset records
(define-map intellectual-property-records
  { asset-id: uint }
  { 
    original-creator: principal,
    current-owner-address: principal, 
    registration-block-height: uint,
    cryptographic-hash: (buff 32),
    metadata-location: (string-utf8 256),
    active-status: bool
  }
)

;; Lookup index preventing duplicate content hash registrations
(define-map content-hash-to-asset-id
  { cryptographic-hash: (buff 32) }
  { asset-id: uint }
)

;; Event emission for IP asset registration
(define-public (emit-registration-event (asset-id uint) (owner-address principal) (content-hash (buff 32)))
  (ok (print { event: "ip-registered", ip-identifier: asset-id, owner: owner-address, content-hash: content-hash }))
)

;; Event emission for ownership transfer
(define-public (emit-transfer-event (asset-id uint) (previous-owner principal) (new-owner-address principal))
  (ok (print { event: "ip-transferred", ip-identifier: asset-id, from: previous-owner, to: new-owner-address }))
)

;; Event emission for metadata updates
(define-public (emit-metadata-update-event (asset-id uint) (owner-address principal))
  (ok (print { event: "ip-updated", ip-identifier: asset-id, owner: owner-address }))
)

;; Event emission for status changes
(define-public (emit-status-change-event (asset-id uint) (new-status bool))
  (ok (print { event: "ip-status-changed", ip-identifier: asset-id, is-active: new-status }))
)

;; Validates whether caller is the contract administrator
(define-private (caller-is-administrator)
  (is-eq tx-sender (var-get administrator-address))
)

;; Checks if provided principal address is valid and not zero address
(define-private (validate-principal-address (address-to-check principal))
  (not (is-eq address-to-check 'SP000000000000000000002Q6VF78)))

;; Verifies that metadata string is not empty
(define-private (validate-metadata-string (metadata-string (string-utf8 256)))
  (> (len metadata-string) u0))

;; Confirms asset identifier is within valid range
(define-private (validate-asset-identifier (asset-id uint))
  (and 
    (> asset-id u0)
    (<= asset-id (var-get total-registered-assets))
  )
)

;; Transfers administrative control to a new address
(define-public (reassign-administrator (new-administrator-address principal))
  (begin
    (asserts! (caller-is-administrator) ERR-NOT-ADMINISTRATOR)
    (asserts! (validate-principal-address new-administrator-address) ERR-INVALID-PRINCIPAL)
    (var-set administrator-address new-administrator-address)
    (ok true)
  )
)

;; Updates the fee required for registering new IP assets
(define-public (modify-registration-fee (updated-fee-amount uint))
  (begin
    (asserts! (caller-is-administrator) ERR-NOT-ADMINISTRATOR)
    (asserts! (<= updated-fee-amount max-registration-fee) ERR-MAX-FEE-EXCEEDED)
    (var-set asset-registration-fee updated-fee-amount)
    (ok true)
  )
)

;; Registers a new intellectual property asset with cryptographic proof
(define-public (create-ip-registration (content-hash (buff 32)) (metadata-uri (string-utf8 256)))
  (let
    (
      (new-asset-identifier (+ (var-get total-registered-assets) u1))
      (required-fee (var-get asset-registration-fee))
    )
    (asserts! (is-eq (len content-hash) u32) ERR-INVALID-HASH-LENGTH)
    (asserts! (not (is-eq content-hash 0x0000000000000000000000000000000000000000000000000000000000000000)) ERR-EMPTY-HASH-VALUE)
    (asserts! (is-none (map-get? content-hash-to-asset-id { cryptographic-hash: content-hash })) ERR-DUPLICATE-HASH-ENTRY)
    (asserts! (validate-metadata-string metadata-uri) ERR-EMPTY-METADATA)
    
    (if (> required-fee u0)
      (unwrap! (stx-transfer? required-fee tx-sender (as-contract tx-sender)) ERR-UNAUTHORIZED-ACCESS)
      true
    )
    
    (map-set intellectual-property-records
      { asset-id: new-asset-identifier }
      { 
        original-creator: tx-sender, 
        current-owner-address: tx-sender,
        registration-block-height: block-height, 
        cryptographic-hash: content-hash,
        metadata-location: metadata-uri,
        active-status: true
      }
    )
    
    (map-set content-hash-to-asset-id
      { cryptographic-hash: content-hash }
      { asset-id: new-asset-identifier }
    )
    
    (var-set total-registered-assets new-asset-identifier)
    
    (unwrap! (emit-registration-event new-asset-identifier tx-sender content-hash) ERR-UNAUTHORIZED-ACCESS)
    
    (ok new-asset-identifier)
  )
)

;; Transfers ownership of an IP asset to a different principal
(define-public (execute-ownership-transfer (asset-id uint) (recipient-address principal))
  (begin
    (asserts! (validate-asset-identifier asset-id) ERR-INVALID-IP-IDENTIFIER)
    (asserts! (validate-principal-address recipient-address) ERR-INVALID-PRINCIPAL)
    
    (let
      (
        (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
      )
      (asserts! (is-some asset-record) ERR-IP-RECORD-NOT-FOUND)
      (let
        (
          (asset-data (unwrap-panic asset-record))
        )
        (asserts! (is-eq tx-sender (get current-owner-address asset-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get active-status asset-data) ERR-REGISTRATION-REVOKED)
        
        (map-set intellectual-property-records
          { asset-id: asset-id }
          (merge asset-data { current-owner-address: recipient-address })
        )
        
        (unwrap! (emit-transfer-event asset-id tx-sender recipient-address) ERR-UNAUTHORIZED-ACCESS)
        
        (ok true)
      )
    )
  )
)

;; Updates the metadata URI for an existing IP asset
(define-public (modify-asset-metadata (asset-id uint) (updated-metadata-uri (string-utf8 256)))
  (begin
    (asserts! (validate-asset-identifier asset-id) ERR-INVALID-IP-IDENTIFIER)
    (asserts! (validate-metadata-string updated-metadata-uri) ERR-EMPTY-METADATA)
    
    (let
      (
        (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
      )
      (asserts! (is-some asset-record) ERR-IP-RECORD-NOT-FOUND)
      (let
        (
          (asset-data (unwrap-panic asset-record))
        )
        (asserts! (is-eq tx-sender (get current-owner-address asset-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get active-status asset-data) ERR-REGISTRATION-REVOKED)
        
        (map-set intellectual-property-records
          { asset-id: asset-id }
          (merge asset-data { metadata-location: updated-metadata-uri })
        )
        
        (unwrap! (emit-metadata-update-event asset-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
        
        (ok true)
      )
    )
  )
)

;; Activates or deactivates an IP registration
(define-public (toggle-registration-status (asset-id uint) (status-flag bool))
  (begin
    (asserts! (validate-asset-identifier asset-id) ERR-INVALID-IP-IDENTIFIER)
    
    (let
      (
        (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
      )
      (asserts! (is-some asset-record) ERR-IP-RECORD-NOT-FOUND)
      (let
        (
          (asset-data (unwrap-panic asset-record))
        )
        (asserts! (or 
                    (is-eq tx-sender (get current-owner-address asset-data))
                    (caller-is-administrator)
                  ) 
                  ERR-UNAUTHORIZED-ACCESS)
        
        (map-set intellectual-property-records
          { asset-id: asset-id }
          (merge asset-data { active-status: status-flag })
        )
        
        (unwrap! (emit-status-change-event asset-id status-flag) ERR-UNAUTHORIZED-ACCESS)
        
        (ok true)
      )
    )
  )
)

;; Registers multiple IP assets in a single transaction
(define-public (register-multiple-assets
                (first-hash (buff 32)) (first-metadata (string-utf8 256))
                (second-hash (optional (buff 32))) (second-metadata (optional (string-utf8 256)))
                (third-hash (optional (buff 32))) (third-metadata (optional (string-utf8 256))))
  (let
    (
      (first-registration-id (try! (create-ip-registration first-hash first-metadata)))
      (registration-ids (list first-registration-id))
    )
    (if (and (is-some second-hash) (is-some second-metadata))
      (let
        (
          (second-registration-id (try! (create-ip-registration (unwrap! second-hash (err u0)) (unwrap! second-metadata (err u0)))))
          (updated-ids (append registration-ids second-registration-id))
        )
        (if (and (is-some third-hash) (is-some third-metadata))
          (let
            (
              (third-registration-id (try! (create-ip-registration (unwrap! third-hash (err u0)) (unwrap! third-metadata (err u0)))))
              (complete-ids (append updated-ids third-registration-id))
            )
            (ok complete-ids)
          )
          (ok updated-ids)
        )
      )
      (ok registration-ids)
    )
  )
)

;; Retrieves the current registration fee amount
(define-read-only (fetch-registration-fee)
  (var-get asset-registration-fee)
)

;; Returns the current administrator address
(define-read-only (fetch-administrator-address)
  (var-get administrator-address)
)

;; Gets the current owner of a specific IP asset
(define-read-only (fetch-asset-owner (asset-id uint))
  (let
    (
      (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
    )
    (if (is-some asset-record)
      (ok (get current-owner-address (unwrap-panic asset-record)))
      ERR-IP-RECORD-NOT-FOUND
    )
  )
)

;; Retrieves the original creator of an IP asset
(define-read-only (fetch-original-creator (asset-id uint))
  (let
    (
      (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
    )
    (if (is-some asset-record)
      (ok (get original-creator (unwrap-panic asset-record)))
      ERR-IP-RECORD-NOT-FOUND
    )
  )
)

;; Returns complete registration details for an IP asset
(define-read-only (fetch-complete-asset-record (asset-id uint))
  (let
    (
      (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
    )
    (if (is-some asset-record)
      (ok (unwrap-panic asset-record))
      ERR-IP-RECORD-NOT-FOUND
    )
  )
)

;; Verifies if a provided hash matches the registered hash
(define-read-only (validate-asset-hash (asset-id uint) (hash-to-verify (buff 32)))
  (let
    (
      (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
    )
    (if (is-some asset-record)
      (ok (is-eq (get cryptographic-hash (unwrap-panic asset-record)) hash-to-verify))
      ERR-IP-RECORD-NOT-FOUND
    )
  )
)

;; Checks if a content hash has already been registered
(define-read-only (check-hash-registration-status (content-hash (buff 32)))
  (is-some (map-get? content-hash-to-asset-id { cryptographic-hash: content-hash }))
)

;; Retrieves the asset ID associated with a specific content hash
(define-read-only (lookup-asset-by-hash (content-hash (buff 32)))
  (let
    (
      (hash-mapping (map-get? content-hash-to-asset-id { cryptographic-hash: content-hash }))
    )
    (if (is-some hash-mapping)
      (ok (get asset-id (unwrap-panic hash-mapping)))
      ERR-IP-RECORD-NOT-FOUND
    )
  )
)

;; Checks whether an IP registration is currently active
(define-read-only (check-registration-active-status (asset-id uint))
  (let
    (
      (asset-record (map-get? intellectual-property-records { asset-id: asset-id }))
    )
    (if (is-some asset-record)
      (ok (get active-status (unwrap-panic asset-record)))
      ERR-IP-RECORD-NOT-FOUND
    )
  )
)

;; Returns the total count of registered IP assets
(define-read-only (fetch-total-registered-count)
  (var-get total-registered-assets)
)