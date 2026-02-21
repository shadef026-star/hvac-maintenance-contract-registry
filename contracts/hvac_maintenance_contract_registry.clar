;; title: hvac_maintenance_contract_registry
;; version: 1.0.0
;; summary: Smart contract for HVAC Maintenance Contract Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map contracts
  { contract-id: uint }
  {
    customer: principal,
    property-address: (string-ascii 100),
    service-type: (string-ascii 50),
    monthly-fee: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    technician: principal
  }
)

(define-map technician-assignments
  { technician: principal }
  {
    assigned-contracts: uint,
    total-revenue: uint,
    active: bool
  }
)

(define-data-var next-contract-id uint u1)
(define-data-var total-active-contracts uint u0)

(define-public (register-contract
  (customer principal)
  (address (string-ascii 100))
  (service-type (string-ascii 50))
  (monthly-fee uint)
  (duration-blocks uint)
  (technician principal))
  (let ((contract-id (var-get next-contract-id)))
    (if (is-eq monthly-fee u0)
      (err ERR-INVALID-INPUT)
      (begin
        (map-set contracts
          { contract-id: contract-id }
          {
            customer: customer,
            property-address: address,
            service-type: service-type,
            monthly-fee: monthly-fee,
            start-block: burn-block-height,
            end-block: (+ burn-block-height duration-blocks),
            is-active: true,
            technician: technician
          }
        )
        (var-set next-contract-id (+ contract-id u1))
        (var-set total-active-contracts (+ (var-get total-active-contracts) u1))
        (ok contract-id)
      )
    )
  )
)

(define-public (cancel-contract (contract-id uint))
  (let ((contract (map-get? contracts { contract-id: contract-id })))
    (match contract
      contract-data
      (if (is-eq (get customer contract-data) tx-sender)
        (begin
          (map-set contracts
            { contract-id: contract-id }
            (merge contract-data { is-active: false })
          )
          (var-set total-active-contracts (- (var-get total-active-contracts) u1))
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (assign-technician (contract-id uint) (new-technician principal))
  (let ((contract (map-get? contracts { contract-id: contract-id })))
    (match contract
      contract-data
      (if (is-eq (get customer contract-data) tx-sender)
        (begin
          (map-set contracts
            { contract-id: contract-id }
            (merge contract-data { technician: new-technician })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-contract (contract-id uint))
  (map-get? contracts { contract-id: contract-id })
)

(define-read-only (get-active-contracts-count)
  (ok (var-get total-active-contracts))
)

(define-read-only (get-technician-stats (technician principal))
  (map-get? technician-assignments { technician: technician })
)
