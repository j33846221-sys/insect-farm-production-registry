;; title: insect_farm_production_registry
;; version: 1.0.0
;; summary: Smart contract for Insect Farm Production Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 100),
    created-at: uint,
    active: bool
  }
)

(define-map production-batches
  { batch-id: uint }
  {
    farm-id: uint,
    species: (string-ascii 50),
    quantity: uint,
    harvest-date: uint,
    recorded-at: uint
  }
)

(define-map farm-inventory
  { farm-id: uint, species: (string-ascii 50) }
  { quantity: uint, last-updated: uint }
)

(define-data-var next-farm-id uint u1)
(define-data-var next-batch-id uint u1)

(define-public (register-farm (name (string-ascii 100)) (location (string-ascii 100)))
  (let ((farm-id (var-get next-farm-id)))
    (map-set farms
      { farm-id: farm-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        created-at: burn-block-height,
        active: true
      }
    )
    (var-set next-farm-id (+ farm-id u1))
    (ok farm-id)
  )
)

(define-public (record-production (farm-id uint) (species (string-ascii 50)) (quantity uint) (harvest-date uint))
  (let ((batch-id (var-get next-batch-id)))
    (match (map-get? farms { farm-id: farm-id })
      farm-data
      (if (is-eq (get owner farm-data) tx-sender)
        (begin
          (map-set production-batches
            { batch-id: batch-id }
            {
              farm-id: farm-id,
              species: species,
              quantity: quantity,
              harvest-date: harvest-date,
              recorded-at: burn-block-height
            }
          )
          (var-set next-batch-id (+ batch-id u1))
          (ok batch-id)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-inventory (farm-id uint) (species (string-ascii 50)) (quantity uint))
  (match (map-get? farms { farm-id: farm-id })
    farm-data
    (if (is-eq (get owner farm-data) tx-sender)
      (begin
        (map-set farm-inventory
          { farm-id: farm-id, species: species }
          { quantity: quantity, last-updated: burn-block-height }
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (deactivate-farm (farm-id uint))
  (match (map-get? farms { farm-id: farm-id })
    farm-data
    (if (is-eq (get owner farm-data) tx-sender)
      (begin
        (map-set farms
          { farm-id: farm-id }
          (merge farm-data { active: false })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-farm (farm-id uint))
  (map-get? farms { farm-id: farm-id })
)

(define-read-only (get-batch (batch-id uint))
  (map-get? production-batches { batch-id: batch-id })
)

(define-read-only (get-inventory (farm-id uint) (species (string-ascii 50)))
  (map-get? farm-inventory { farm-id: farm-id, species: species })
)
