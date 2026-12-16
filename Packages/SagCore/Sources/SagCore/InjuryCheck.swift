import Foundation

/// A4: a simple local word list. If the rider's text suggests injury or
/// illness, the app shows a "Call 911" banner above all results.
/// This is a prompt to call, not a diagnosis, so it errs toward showing.
public enum InjuryCheck {
    public static let phrases: [String] = [
        "crash", "crashed", "fell", "fall", "fallen", "hit my head", "hit head", "head hurts", "concussion",
        "bleeding", "blood", "bleed", "cut myself", "broken bone", "broke my", "broken arm", "broken wrist",
        "collarbone", "dizzy", "dizziness", "faint", "fainted", "passed out", "unconscious", "lightheaded",
        "light headed", "chest pain", "chest hurts", "heart", "can't breathe", "cannot breathe",
        "short of breath", "breathing", "stopped sweating", "heat stroke", "heatstroke", "overheated",
        "hypothermia", "shivering", "numb", "seizure", "stroke", "vomit", "vomiting", "throwing up",
        "nausea", "confused", "allergic", "bee sting", "stung", "hit by a car", "hit by car", "injured",
        "injury", "hurt", "pain", "sprained", "swollen", "road rash", "cramping badly",
    ]

    public static let bannerText = "If someone is hurt or sick, call 911 now."

    public static func suggestsInjury(_ text: String) -> Bool {
        let normalized = " " + text.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .components(separatedBy: CharacterSet.letters.union(CharacterSet(charactersIn: "'")).inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ") + " "
        return phrases.contains { normalized.contains(" \($0) ") }
    }
}

/// A3: shown on rider screens.
public let emergencyDisclaimer = "This app does not contact emergency services. If someone is hurt, call 911."
