import Foundation

// Ported from src/utils/readingSpeed.ts

let SPEED_START = 120
let SPEED_STEP = 20
let SPEED_STAGE_MS: Double = 10_000
let SPEED_MAX = 1000

func speedAt(_ elapsedMs: Double) -> Int {
    min(SPEED_MAX, SPEED_START + Int(floor(max(0, elapsedMs) / SPEED_STAGE_MS)) * SPEED_STEP)
}

func estimatedSpeed(_ elapsedMs: Double) -> Int {
    speedAt(max(0, elapsedMs - SPEED_STAGE_MS))
}
