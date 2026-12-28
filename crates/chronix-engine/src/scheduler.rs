use std::time::Duration;

/// Computes exact duration to wait until the next wall-clock second or minute boundary.
/// Matches `ClockFormatter.nextTickDelay` in Swift so idle CPU remains near zero.
pub fn next_clock_tick_delay(epoch_secs: f64, show_seconds: bool) -> Duration {
    let secs = if show_seconds {
        let frac = epoch_secs - epoch_secs.floor();
        (1.0 - frac + 0.002).max(0.02)
    } else {
        let into_minute = epoch_secs.rem_euclid(60.0);
        (60.0 - into_minute + 0.005).max(0.05)
    };
    Duration::from_secs_f64(secs)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn aligns_to_minute_and_second_boundaries() {
        let minute_delay = next_clock_tick_delay(1_700_000_040.0, false);
        assert!(minute_delay.as_secs_f64() > 59.0 && minute_delay.as_secs_f64() <= 60.1);

        let second_delay = next_clock_tick_delay(1_700_000_040.25, true);
        assert!(second_delay.as_secs_f64() > 0.7 && second_delay.as_secs_f64() < 0.8);
    }
}
