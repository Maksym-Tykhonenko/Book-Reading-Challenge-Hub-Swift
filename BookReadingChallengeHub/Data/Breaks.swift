import Foundation

// Ported from src/data/breaks.ts — guided reading-break exercises.
struct BreakStep: Equatable {
    let text: String
    let seconds: Int
}

struct Exercise: Identifiable, Equatable {
    let id: String
    let title: String
    let icon: String
    let description: String
    let steps: [BreakStep]
}

private func steps(_ texts: [String], _ durations: [Int]) -> [BreakStep] {
    texts.enumerated().map { BreakStep(text: $1, seconds: durations[$0]) }
}

let exercises: [Exercise] = [
    Exercise(id: "hands", title: "Hands & Wrists", icon: "🖐",
             description: "Give your hands a gentle pause.",
             steps: steps([
                "Put your book down.",
                "Let your hands rest on your lap.",
                "Open and relax your fingers gently.",
                "Move your wrists only as far as comfortable.",
                "Rest your hands before picking up your book.",
             ], [15, 15, 20, 20, 20])),
    Exercise(id: "breathing", title: "Quiet Breathing", icon: "🌿",
             description: "A quiet pause at your natural rhythm.",
             steps: steps([
                "Sit comfortably.",
                "Relax your shoulders.",
                "Notice your natural breathing.",
                "Breathe easily without holding your breath.",
                "Return to your book when ready.",
             ], [15, 15, 30, 30, 30])),
    Exercise(id: "walk", title: "Walk & Reset", icon: "🚶",
             description: "A short change of scenery.",
             steps: steps([
                "Put your book in a safe place.",
                "Stand up if comfortable.",
                "Walk at your own pace in a clear space.",
                "Pause and look around.",
                "Return to a comfortable reading position.",
             ], [15, 15, 60, 15, 15])),
    Exercise(id: "water", title: "Water Break", icon: "💧",
             description: "Pause and check in with yourself.",
             steps: steps([
                "Set your book aside.",
                "Relax your hands.",
                "Have some water if you would like.",
                "Take a quiet moment.",
                "Return to reading when ready.",
             ], [10, 10, 20, 10, 10])),
    Exercise(id: "eyes", title: "Eye Break", icon: "👁",
             description: "Rest and refresh your eyes between reading sessions.",
             steps: steps([
                "Look away from the page.",
                "Look at a comfortable distant object.",
                "Blink naturally several times.",
                "Close your eyes briefly and relax.",
                "Open your eyes and look around slowly.",
                "Return to your book when you feel ready.",
             ], [10, 20, 15, 15, 15, 15])),
    Exercise(id: "neck", title: "Neck & Shoulders", icon: "🔄",
             description: "Release tension from your reading posture.",
             steps: steps([
                "Sit comfortably and let your shoulders drop naturally.",
                "Slowly roll your shoulders within a comfortable range.",
                "Return your head to a neutral position.",
                "Gently change your sitting position.",
                "Relax your arms and rest your hands.",
             ], [15, 20, 20, 20, 15])),
    Exercise(id: "posture", title: "Posture Reset", icon: "🪑",
             description: "Simple position reminders for comfortable reading.",
             steps: steps([
                "Sit comfortably with your back relaxed, not rigid.",
                "Relax your shoulders.",
                "Place your feet in a comfortable position.",
                "Hold your book at a comfortable height.",
                "Gently change your position.",
                "Notice how you feel before returning to your book.",
             ], [15, 15, 15, 15, 15, 15])),
    Exercise(id: "relax", title: "Quick Relaxation", icon: "✨",
             description: "A brief moment to unwind before returning to the page.",
             steps: steps([
                "Put the book or device down.",
                "Relax your hands and arms.",
                "Breathe naturally and let your shoulders soften.",
                "Make a small, comfortable change in position.",
                "Look into the distance for a moment.",
                "Prepare to return to reading at your own pace.",
             ], [15, 20, 25, 20, 20, 20])),
    Exercise(id: "guided", title: "Guided Break", icon: "🎯",
             description: "A full guided break with your personal reading guide.",
             steps: steps([
                "Put the book down gently.",
                "Let your arms rest comfortably.",
                "Look away at something in the distance.",
                "Blink naturally and relax your face.",
                "Change your sitting position comfortably.",
                "Take a quiet moment for yourself.",
                "Pick up your book when you feel ready.",
             ], [15, 15, 20, 15, 20, 20, 15])),
]

func exercise(id: String) -> Exercise {
    exercises.first { $0.id == id } ?? exercises[4]
}

func timedBreak(minutes: Int) -> Exercise {
    let base = exercises.first { $0.id == "guided" }!
    let seconds = minutes * 60
    let count = base.steps.count
    let title = minutes == 1 ? "Quick Break" : minutes == 3 ? "Standard Break" : "Full Break"
    let newSteps = base.steps.enumerated().map { index, step in
        BreakStep(text: step.text, seconds: seconds / count + (index < seconds % count ? 1 : 0))
    }
    return Exercise(id: "timed-\(minutes)", title: title, icon: base.icon,
                    description: base.description, steps: newSteps)
}
