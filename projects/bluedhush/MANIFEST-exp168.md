# EXP168 manifest
Base EXP167. Log BHOverlay-22a963fd: dual done x2 then crash, no refresh/strip log.
Fix: sw_rowHeight160 no longer calls cellForRowAtIndexPath during begin/endUpdates height recalc (host setUser reentry); stale-row uid guard moved to refresh strip step; v168 step logs. Dual/badge/strip/height stay default on. Zero feature deletion.
