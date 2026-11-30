import Foundation

/// Talks to macOS via the commands from Apple's support article
/// (https://support.apple.com/en-us/149248):
///   off: sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0
///   on:  sudo defaults delete com.apple.CoreBrightness LEBacklightMode
///
/// `sudo -n` never prompts. It only works after `install-helper.sh` has
/// installed a sudoers rule that allows exactly these commands without a password.
enum LogoController {
    static let defaults = "/usr/bin/defaults"
    static let domain = "com.apple.CoreBrightness"
    static let key = "LEBacklightMode"

    enum Failure: Error {
        case notAuthorized   // sudoers rule missing
        case failed(String)

        var message: String {
            switch self {
            case .notAuthorized:
                return "Keine Berechtigung – bitte einmalig install-helper.sh ausführen."
            case .failed(let text):
                return text
            }
        }
    }

    private struct Output {
        let status: Int32
        let stdout: String
        let stderr: String
    }

    private static func sudoDefaults(_ args: [String]) -> Output {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        process.arguments = ["-n", defaults] + args
        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        do {
            try process.run()
        } catch {
            return Output(status: -1, stdout: "", stderr: error.localizedDescription)
        }
        process.waitUntilExit()
        let o = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let e = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return Output(status: process.terminationStatus,
                      stdout: o.trimmingCharacters(in: .whitespacesAndNewlines),
                      stderr: e.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private static func isSudoRefusal(_ output: Output) -> Bool {
        output.stderr.hasPrefix("sudo:")
    }

    /// true = logo glows (default), false = turned off.
    static func readGlowing() -> Result<Bool, Failure> {
        let r = sudoDefaults(["read", domain, key])
        if r.status == 0 {
            return .success(r.stdout != "0")
        }
        if isSudoRefusal(r) { return .failure(.notAuthorized) }
        if r.stderr.contains("Could not find key") || r.stderr.contains("does not exist") || r.stderr.contains("not found") {
            return .success(true) // key absent → macOS default → glowing
        }
        return .failure(.failed(r.stderr.isEmpty ? "Status konnte nicht gelesen werden." : r.stderr))
    }

    static func setGlowing(_ glowing: Bool) -> Result<Bool, Failure> {
        let r = glowing
            ? sudoDefaults(["delete", domain, key])
            : sudoDefaults(["write", domain, key, "-int", "0"])
        if isSudoRefusal(r) { return .failure(.notAuthorized) }
        // `delete` fails harmlessly if the key is already gone, so verify by reading back.
        return readGlowing()
    }
}
