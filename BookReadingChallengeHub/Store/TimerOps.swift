import Foundation

// Timer transforms ported from src/hooks/useTimer.ts. Deadlines are absolute
// epoch milliseconds (matching the RN Date.now() storage format).

private func nowMillis(_ date: Date) -> Double { date.timeIntervalSince1970 * 1000 }

func timerRemaining(_ timer: TimerRecord, now: Date) -> Int {
    if let deadline = timer.deadline {
        return max(0, Int(ceil((deadline - nowMillis(now)) / 1000)))
    }
    return Int(timer.remaining)
}

func setTimer(_ state: AppData, key: String, _ value: TimerRecord?) -> AppData {
    var next = state
    if let value { next.timers[key] = value } else { next.timers.removeValue(forKey: key) }
    return next
}

func startTimer(_ state: AppData, key: String, seconds: Double, now: Date = Date(),
                phase: String? = nil, pomodoro: Bool? = nil, nextBreak: Double? = nil) -> AppData {
    guard seconds.isFinite, seconds > 0 else { return state }
    let book = state.books.first { $0.id == state.currentBookId }
    let record = TimerRecord(
        id: "\(key)-\(Int(nowMillis(now)))",
        duration: seconds,
        remaining: seconds,
        deadline: nowMillis(now) + seconds * 1000,
        phase: phase,
        bookId: book?.id,
        startPage: book?.current,
        pomodoro: pomodoro,
        nextBreak: nextBreak
    )
    return setTimer(state, key: key, record)
}

func pauseTimer(_ state: AppData, key: String, now: Date = Date()) -> AppData {
    guard var timer = state.timers[key], let deadline = timer.deadline else { return state }
    timer.remaining = Double(max(0, Int(ceil((deadline - nowMillis(now)) / 1000))))
    timer.deadline = nil
    return setTimer(state, key: key, timer)
}

func resumeTimer(_ state: AppData, key: String, now: Date = Date()) -> AppData {
    guard var timer = state.timers[key], timer.deadline == nil else { return state }
    timer.deadline = nowMillis(now) + timer.remaining * 1000
    return setTimer(state, key: key, timer)
}

func extendTimer(_ state: AppData, key: String, seconds: Double, now: Date = Date()) -> AppData {
    guard var timer = state.timers[key], seconds > 0 else { return state }
    let remaining = Double(timerRemaining(timer, now: now))
    timer.duration += seconds
    timer.remaining = remaining + seconds
    if let deadline = timer.deadline {
        timer.deadline = max(nowMillis(now), deadline) + seconds * 1000
    }
    return setTimer(state, key: key, timer)
}

/// View-facing wrapper mirroring the useTimer() return shape.
@MainActor
struct ReadingTimer {
    let store: AppStore
    let key: String
    var now: Date

    var timer: TimerRecord? { store.state.timers[key] }
    var remaining: Int { timer.map { timerRemaining($0, now: now) } ?? 0 }
    var running: Bool { timer?.deadline != nil }

    func start(_ seconds: Double, phase: String? = nil, pomodoro: Bool? = nil, nextBreak: Double? = nil) {
        store.update { startTimer($0, key: key, seconds: seconds, phase: phase, pomodoro: pomodoro, nextBreak: nextBreak) }
    }
    func set(_ record: TimerRecord) { store.update { setTimer($0, key: key, record) } }
    func pause() { store.update { pauseTimer($0, key: key) } }
    func resume() { store.update { resumeTimer($0, key: key) } }
    func clear() { store.update { setTimer($0, key: key, nil) } }
    func extend(_ seconds: Double) { store.update { extendTimer($0, key: key, seconds: seconds) } }
}
