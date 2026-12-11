import os

/// Shared signposter for Instruments (os_signpost, subsystem `dev.qson.sonic`). Near-free when nobody records.
let launcherSignposter = OSSignposter(subsystem: "dev.qson.sonic", category: "launcher")
