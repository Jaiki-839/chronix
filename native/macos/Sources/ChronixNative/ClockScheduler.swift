import Foundation
import AppKit

/// Wall-clock aligned, power-efficient scheduler for clock widgets.
/// Fires once per minute when seconds are hidden and once per second when visible,
/// coalescing wakeups with explicit leeway so Apple Silicon efficiency cores stay idle.
public final class ClockScheduler {
    private var timer: DispatchSourceTimer?
    private var tickSeconds: Bool = false
    private var onTick: (() -> Void)?
    private var observers: [NSObjectProtocol] = []

    public init() {
        registerSystemObservers()
    }

    deinit {
        stop()
        for observer in observers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            NotificationCenter.default.removeObserver(observer)
        }
    }

    public func start(showSeconds: Bool, onTick: @escaping () -> Void) {
        self.tickSeconds = showSeconds
        self.onTick = onTick
        onTick()
        scheduleNext()
    }

    public func updateCadence(showSeconds: Bool) {
        guard showSeconds != tickSeconds else { return }
        tickSeconds = showSeconds
        onTick?()
        scheduleNext()
    }

    public func stop() {
        timer?.cancel()
        timer = nil
        onTick = nil
    }

    private func scheduleNext() {
        timer?.cancel()
        timer = nil
        guard onTick != nil else { return }

        let now = Date()
        let delay = ClockFormatter.nextTickDelay(from: now, showSeconds: tickSeconds)
        let leewayMs = tickSeconds ? 25 : 250

        let source = DispatchSource.makeTimerSource(queue: .main)
        source.schedule(
            deadline: .now() + .milliseconds(Int((delay * 1000.0).rounded())),
            repeating: .never,
            leeway: .milliseconds(leewayMs)
        )
        source.setEventHandler { [weak self] in
            guard let self = self else { return }
            self.onTick?()
            self.scheduleNext()
        }
        timer = source
        source.resume()
    }

    private func registerSystemObservers() {
        let wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.onTick?()
            self?.scheduleNext()
        }
        observers.append(wakeObserver)

        let clockObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.NSSystemClockDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.onTick?()
            self?.scheduleNext()
        }
        observers.append(clockObserver)

        let tzObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.NSSystemTimeZoneDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.onTick?()
            self?.scheduleNext()
        }
        observers.append(tzObserver)
    }
}
