import LocalAuthentication

/// Asks iOS whether the person holding the phone is its owner: Face ID or Touch ID, then the passcode.
enum DeviceOwner {
    enum Answer: Sendable {
        case confirmed
        /// Cancelled, or not recognised.
        case refused
        /// The phone has no passcode, so there is nobody to ask for (ADR-0080).
        case noPasscode
    }

    /// - Parameter reason: iOS shows it with Touch ID and above the passcode. Face ID shows the app's own text.
    static func confirm(_ reason: String) async -> Answer {
        // A context that was used once stays unlocked, so every question gets its own.
        let context = LAContext()
        var problem: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &problem) else {
            // Only this one answer may open the app, so it is checked to the letter.
            let hasNoPasscode = problem?.domain == LAError.errorDomain && problem?.code == LAError.passcodeNotSet.rawValue
            return hasNoPasscode ? .noPasscode : .refused
        }
        let isOwner = try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        return isOwner == true ? .confirmed : .refused
    }

    /// "Face ID", "Touch ID" or "Optic ID". Nil when this phone has none, or it isn't set up.
    static var biometryName: String? {
        let context = LAContext()
        // iOS fills in the type only after this question.
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return nil }
        return switch context.biometryType {
        case .faceID: "Face ID"
        case .touchID: "Touch ID"
        case .opticID: "Optic ID"
        case .none: nil
        @unknown default: nil
        }
    }
}
