import Foundation
import AppKit
import LocalAuthentication
import QuartzCore

class TimerOverlayWindow: NSWindow {
    private let lockImageView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let badgeView = NSView()
    private let badgeLabel = NSTextField(labelWithString: "")
    private let progressFill = NSView()
    private let maxTimeout: CGFloat
    private let width: CGFloat = 360
    private let height: CGFloat = 54
    
    init(timeout: Int) {
        self.maxTimeout = CGFloat(timeout)
        
        // Find the center near the top of the main screen
        let screenFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let rect = NSRect(
            x: (screenFrame.width - width) / 2,
            y: screenFrame.height - height - 60, // Float near the top center of the screen
            width: width,
            height: height
        )
        
        super.init(
            contentRect: rect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        self.isReleasedWhenClosed = false
        self.isOpaque = false
        self.backgroundColor = NSColor.clear
        self.level = .statusBar // Float above all windows and menu bar
        self.hasShadow = true
        self.ignoresMouseEvents = true
        
        // Visual effect view (HUD dark glassmorphism)
        let effectView = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        effectView.blendingMode = .behindWindow
        effectView.material = .hudWindow
        effectView.state = .active
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = 27.0 // Perfect capsule shape (half of height)
        effectView.layer?.borderWidth = 1.0
        effectView.layer?.borderColor = NSColor(white: 1.0, alpha: 0.15).cgColor
        effectView.layer?.masksToBounds = true
        self.contentView = effectView
        
        // Progress bar track (full width at the bottom)
        let progressTrack = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 3))
        progressTrack.wantsLayer = true
        progressTrack.layer?.backgroundColor = NSColor(white: 1.0, alpha: 0.08).cgColor
        effectView.addSubview(progressTrack)
        
        // Progress bar fill
        progressFill.frame = NSRect(x: 0, y: 0, width: width, height: 3)
        progressFill.wantsLayer = true
        effectView.addSubview(progressFill)
        
        // Lock Icon (SF Symbol)
        lockImageView.frame = NSRect(x: 18, y: (height - 22) / 2, width: 22, height: 22)
        let iconConfig = NSImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        lockImageView.image = NSImage(systemSymbolName: "lock.shield.fill", accessibilityDescription: "Locked")?.withSymbolConfiguration(iconConfig)
        lockImageView.imageFrameStyle = .none
        effectView.addSubview(lockImageView)
        
        // Title Label
        titleLabel.frame = NSRect(x: 48, y: 27, width: 200, height: 18)
        titleLabel.alignment = .left
        titleLabel.textColor = NSColor.white
        titleLabel.font = NSFont.systemFont(ofSize: 13, weight: .bold)
        titleLabel.isEditable = false
        titleLabel.isSelectable = false
        titleLabel.drawsBackground = false
        titleLabel.isBordered = false
        titleLabel.stringValue = "Google Chrome"
        effectView.addSubview(titleLabel)
        
        // Subtitle Label
        subtitleLabel.frame = NSRect(x: 48, y: 10, width: 200, height: 16)
        subtitleLabel.alignment = .left
        subtitleLabel.textColor = NSColor(white: 1.0, alpha: 0.6)
        subtitleLabel.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        subtitleLabel.isEditable = false
        subtitleLabel.isSelectable = false
        subtitleLabel.drawsBackground = false
        subtitleLabel.isBordered = false
        subtitleLabel.stringValue = "Locked for your security"
        effectView.addSubview(subtitleLabel)
        
        // Thin separator before the timer badge
        let separator = NSView(frame: NSRect(x: 278, y: 13, width: 1, height: 28))
        separator.wantsLayer = true
        separator.layer?.backgroundColor = NSColor(white: 1.0, alpha: 0.12).cgColor
        effectView.addSubview(separator)
        
        // Timer Badge View
        badgeView.frame = NSRect(x: 294, y: 13, width: 48, height: 28)
        badgeView.wantsLayer = true
        badgeView.layer?.cornerRadius = 14
        badgeView.layer?.backgroundColor = NSColor(white: 0.0, alpha: 0.25).cgColor
        badgeView.layer?.borderWidth = 1.0
        badgeView.layer?.borderColor = NSColor(white: 1.0, alpha: 0.08).cgColor
        effectView.addSubview(badgeView)
        
        // Timer Badge Label
        badgeLabel.frame = NSRect(x: 0, y: 5, width: 48, height: 18)
        badgeLabel.alignment = .center
        badgeLabel.isEditable = false
        badgeLabel.isSelectable = false
        badgeLabel.drawsBackground = false
        badgeLabel.isBordered = false
        badgeView.addSubview(badgeLabel)
        
        updateTimer(secondsLeft: timeout)
    }
    
    func updateTimer(secondsLeft: Int) {
        let isCritical = secondsLeft <= 5
        let color = isCritical 
            ? NSColor(red: 255/255, green: 69/255, blue: 58/255, alpha: 1.0)  // Dynamic Crimson Red
            : NSColor(red: 255/255, green: 159/255, blue: 10/255, alpha: 1.0) // Dynamic System Orange
        
        // Set dynamic tint colors for premium visual coordination
        lockImageView.contentTintColor = color
        progressFill.layer?.backgroundColor = color.cgColor
        
        // Set up the countdown text inside the pill badge
        let textAttr: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .heavy),
            .foregroundColor: color
        ]
        badgeLabel.attributedStringValue = NSAttributedString(string: "\(secondsLeft)s", attributes: textAttr)
        
        // Smoothly adjust progress bar width
        let ratio = max(0.0, min(1.0, CGFloat(secondsLeft) / maxTimeout))
        let targetWidth = width * ratio
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.1
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            self.progressFill.animator().frame = NSRect(x: 0, y: 0, width: targetWidth, height: 3)
        }
    }
}

class ChromeProtector {
    var timeoutSeconds: Int = 10
    var isAuthenticated = false
    var isPrompting = false
    var isSessionActive = true
    var firstDetectionTime: Date? = nil
    var lastPromptTime: Date? = nil
    var timer: DispatchSourceTimer? = nil
    var overlayWindow: TimerOverlayWindow? = nil
    
    init() {
        self.timeoutSeconds = loadConfig()
    }
    
    func loadConfig() -> Int {
        let defaultTimeout = 10
        let configPath = "/Users/prosenjitsinha/.gemini/antigravity/scratch/chrome-touchid-protector/config.json"
        
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: configPath) {
            NSLog("[ChromeProtector] Configuration file not found at \(configPath). Using default timeout of \(defaultTimeout)s.")
            return defaultTimeout
        }
        
        do {
            let data = try Data(contentsOf: URL(fileURLWithPath: configPath))
            if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
               let timeout = json["timeout_seconds"] as? Int {
                 NSLog("[ChromeProtector] Loaded configuration. Timeout: \(timeout)s.")
                 return timeout
            }
        } catch {
            NSLog("[ChromeProtector] Error reading configuration: \(error.localizedDescription). Using default timeout of \(defaultTimeout)s.")
        }
        
        return defaultTimeout
    }
    
    func start() {
        NSLog("[ChromeProtector] Starting Chrome Touch ID Protector...")
        
        // 1. Observe screen locking to instantly lock Chrome
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.screenIsLocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            NSLog("[ChromeProtector] Screen locked. Resetting session authentication state.")
            self?.resetAuthenticationState()
        }
        
        // 2. Observe system sleep to lock Chrome
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            NSLog("[ChromeProtector] System sleeping. Resetting session authentication state.")
            self?.resetAuthenticationState()
        }
        
        // 3. Observe Fast User Switching events
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.sessionDidResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            NSLog("[ChromeProtector] Session resigned active (Fast User Switching). Pausing checks.")
            self?.isSessionActive = false
            self?.resetAuthenticationState() // Lock session for safety when switching out
        }
        
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            NSLog("[ChromeProtector] Session became active again. Resuming checks.")
            self?.isSessionActive = true
        }
        
        let t = DispatchSource.makeTimerSource(queue: DispatchQueue.main)
        t.schedule(deadline: .now(), repeating: 0.1) // Check 10 times per second for instant reaction
        t.setEventHandler { [weak self] in
            self?.tick()
        }
        t.resume()
        self.timer = t
    }
    
    func resetAuthenticationState() {
        self.isAuthenticated = false
        self.firstDetectionTime = nil
        self.isPrompting = false
        destroyOverlay()
    }
    
    func destroyOverlay() {
        if let window = overlayWindow {
            window.close()
            overlayWindow = nil
            NSLog("[ChromeProtector] Destroyed countdown overlay window.")
        }
    }
    
    func showOverlay() {
        if overlayWindow == nil {
            overlayWindow = TimerOverlayWindow(timeout: timeoutSeconds)
            overlayWindow?.orderFrontRegardless()
            NSLog("[ChromeProtector] Displayed countdown overlay window.")
        }
    }
    
    func isScreenLocked() -> Bool {
        guard let sessionInfo = CGSessionCopyCurrentDictionary() as NSDictionary? else {
            return false
        }
        if let isLocked = sessionInfo["CGSSessionScreenIsLocked"] as? Bool {
            return isLocked
        }
        if let isLockedNumber = sessionInfo["CGSSessionScreenIsLocked"] as? NSNumber {
            return isLockedNumber.boolValue
        }
        return false
    }
    
    func tick() {
        if !isSessionActive {
            // Session is not active (Fast User Switching). Pause all operations.
            return
        }
        
        if isScreenLocked() {
            // Screen is locked. Pause all operations so we don't start countdowns or kill Chrome.
            return
        }
        
        let chromeApps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.Chrome")
        
        if chromeApps.isEmpty {
            if firstDetectionTime != nil {
                NSLog("[ChromeProtector] Chrome is no longer running. Resetting detection state.")
                firstDetectionTime = nil
                destroyOverlay()
            }
            return
        }
        
        if isAuthenticated {
            destroyOverlay()
            return
        }
        
        if firstDetectionTime == nil {
            firstDetectionTime = Date()
            showOverlay()
            NSLog("[ChromeProtector] Chrome detected running. Starting \(timeoutSeconds) seconds authentication countdown.")
        }
        
        let elapsed = Date().timeIntervalSince(firstDetectionTime!)
        let remaining = Int(ceil(Double(timeoutSeconds) - elapsed))
        
        if remaining <= 0 {
            NSLog("[ChromeProtector] Authentication timeout reached. Closing Chrome.")
            terminateChrome(chromeApps)
            firstDetectionTime = nil
            isPrompting = false
            destroyOverlay()
            return
        }
        
        // Update the overlay window countdown
        overlayWindow?.updateTimer(secondsLeft: max(0, remaining))
        showOverlay() // Ensure it stays on top
        
        hideChrome(chromeApps)
        
        let now = Date()
        let canPrompt = !isPrompting && (lastPromptTime == nil || now.timeIntervalSince(lastPromptTime!) > 2.0)
        
        if canPrompt {
            promptForAuthentication()
        }
    }
    
    func hideChrome(_ apps: [NSRunningApplication]) {
        for app in apps {
            if !app.isHidden {
                NSLog("[ChromeProtector] Chrome window is visible. Hiding it to block access.")
                app.hide()
            }
        }
    }
    
    func terminateChrome(_ apps: [NSRunningApplication]) {
        for app in apps {
            NSLog("[ChromeProtector] Terminating Chrome process (PID: \(app.processIdentifier)).")
            if !app.terminate() {
                NSLog("[ChromeProtector] Standard termination failed. Force terminating.")
                app.forceTerminate()
            }
        }
    }
    
    func promptForAuthentication() {
        isPrompting = true
        lastPromptTime = Date()
        NSLog("[ChromeProtector] Displaying Touch ID authentication prompt...")
        
        let context = LAContext()
        var error: NSError?
        
        // Restrict strictly to Touch ID (biometrics-only, no password fallback)
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            let reason = "Google Chrome is locked. Please authenticate using Touch ID to unlock it."
            
            // Bring the app to the foreground so the system Touch ID dialog immediately gets input focus
            NSApp.activate(ignoringOtherApps: true)
            
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, authError in
                DispatchQueue.main.async {
                    self.isPrompting = false
                    if success {
                        NSLog("[ChromeProtector] Authentication successful!")
                        self.isAuthenticated = true
                        self.destroyOverlay()
                        
                        let chromeApps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.Chrome")
                        for app in chromeApps {
                            app.unhide()
                            app.activate(options: .activateIgnoringOtherApps)
                        }
                        NSLog("[ChromeProtector] Chrome unlocked successfully.")
                    } else {
                        let errStr = authError?.localizedDescription ?? "Unknown error"
                        NSLog("[ChromeProtector] Authentication failed or cancelled: \(errStr)")
                    }
                }
            }
        } else {
            let errStr = error?.localizedDescription ?? "Touch ID authentication not available or no fingerprints enrolled"
            NSLog("[ChromeProtector] Touch ID biometrics policy cannot be evaluated: \(errStr)")
            // If Touch ID is not configured, supported, or enrolled, close Chrome to prevent unauthorized bypass
            let chromeApps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.Chrome")
            terminateChrome(chromeApps)
        }
    }
}

// Initialize AppKit application
let app = NSApplication.shared
app.setActivationPolicy(.accessory) // Runs as a background agent (no Dock icon, but has UI access)

let protector = ChromeProtector()
protector.start()

// Run the AppKit event loop to manage the visual overlay and background events
app.run()
