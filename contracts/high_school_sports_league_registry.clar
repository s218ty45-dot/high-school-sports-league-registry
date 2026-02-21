;; title: high_school_sports_league_registry
;; version: 1.0.0
;; summary: Smart contract for High School Sports League Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var league-owner principal tx-sender)
(define-data-var total-teams uint u0)
(define-data-var total-players uint u0)

(define-map teams
  { team-id: uint }
  {
    name: (string-ascii 100),
    school: (string-ascii 100),
    coach: principal,
    sport: (string-ascii 50),
    created-at: uint,
    player-count: uint
  }
)

(define-map players
  { player-id: uint }
  {
    name: (string-ascii 100),
    team-id: uint,
    jersey-number: uint,
    position: (string-ascii 50),
    registered-at: uint
  }
)

(define-map team-lookup
  { school: (string-ascii 100), sport: (string-ascii 50) }
  { team-id: uint }
)

(define-read-only (get-team (team-id uint))
  (map-get? teams { team-id: team-id })
)

(define-read-only (get-player (player-id uint))
  (map-get? players { player-id: player-id })
)

(define-read-only (get-team-by-school (school (string-ascii 100)) (sport (string-ascii 50)))
  (map-get? team-lookup { school: school, sport: sport })
)

(define-public (register-team (team-id uint) (name (string-ascii 100)) (school (string-ascii 100)) (coach principal) (sport (string-ascii 50)))
  (let ((existing (map-get? teams { team-id: team-id })))
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set teams
          { team-id: team-id }
          {
            name: name,
            school: school,
            coach: coach,
            sport: sport,
            created-at: burn-block-height,
            player-count: u0
          }
        )
        (map-set team-lookup
          { school: school, sport: sport }
          { team-id: team-id }
        )
        (var-set total-teams (+ (var-get total-teams) u1))
        (ok team-id)
      )
    )
  )
)

(define-public (register-player (player-id uint) (name (string-ascii 100)) (team-id uint) (jersey uint) (position (string-ascii 50)))
  (let ((team (map-get? teams { team-id: team-id })))
    (if (is-none team)
      (err ERR-NOT-FOUND)
      (let ((existing-player (map-get? players { player-id: player-id })))
        (if (is-some existing-player)
          (err ERR-ALREADY-EXISTS)
          (begin
            (map-set players
              { player-id: player-id }
              {
                name: name,
                team-id: team-id,
                jersey-number: jersey,
                position: position,
                registered-at: burn-block-height
              }
            )
            (var-set total-players (+ (var-get total-players) u1))
            (ok player-id)
          )
        )
      )
    )
  )
)

(define-public (update-team-coach (team-id uint) (new-coach principal))
  (let ((team (map-get? teams { team-id: team-id })))
    (if (not (is-eq tx-sender (var-get league-owner)))
      (err ERR-UNAUTHORIZED)
      (if (is-none team)
        (err ERR-NOT-FOUND)
        (begin
          (map-set teams
            { team-id: team-id }
            (merge (unwrap-panic team) { coach: new-coach })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (deregister-team (team-id uint))
  (let ((team (map-get? teams { team-id: team-id })))
    (if (not (is-eq tx-sender (var-get league-owner)))
      (err ERR-UNAUTHORIZED)
      (if (is-none team)
        (err ERR-NOT-FOUND)
        (begin
          (map-delete teams { team-id: team-id })
          (var-set total-teams (- (var-get total-teams) u1))
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-total-teams)
  (ok (var-get total-teams))
)
