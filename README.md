# xcode-corrate
Ios app that reads the heart rate from a bluetooth smart heart rate device and announces it with audio as often as you like.

App-name on the app store: Corrate

## Training templates

The modern Fartlek Audio Coach includes these presets, each with a 10-minute warmup:

| Template | Coaching | Lower–upper target (% of maximum HR) |
| --- | --- | --- |
| VO₂ Max Intervals | 4 interval laps | 65–92% |
| Zone 2 Low Aerobic | Stay in range until stopped | 60–70% |
| Zone 4 High Aerobic | Stay in range until stopped | 80–90% |

VO₂ Max Intervals alternates hard efforts with easy recovery. A lap completes after
the heart rate reaches the upper target and then recovers to the lower target.

The aerobic presets use **Stay in range** mode. After warmup, Zone 2 announces:

- In range: “Stay between 60 and 70 percent of max heart rate.”
- Below 60%: “Speed up to stay between 60 and 70 percent of max heart rate.”
- Above 70%: “Slow down to stay between 60 and 70 percent of max heart rate.”

Both boundaries are included. Guidance is announced when entering or leaving the
range, with a 30-second cooldown between range instructions to avoid chatter near
a boundary. The first instruction is immediate after warmup. During the cooldown,
crossings are not queued; the next fresh reading after it expires gives guidance
only if your position differs from the last announced position. Regular heart-rate
announcements keep their own schedule. BPM mode speaks the converted BPM limits instead.
There are no laps or automatic completion; press Stop to finish. The editor lets
you switch any single-block workout to Stay in range and adjust its limits.
Heart-rate lag can cause overshoot, so coaching cannot guarantee staying in range.

Zones follow the app's five-zone, percentage-of-maximum-HR model. Zone 2 is an easy
aerobic effort; Zone 4 is a hard/threshold effort, not easy endurance. The exact upper
boundary is classified as the next zone by the live zone display. Individual
thresholds vary. Set your maximum heart rate appropriately, adjust targets and lap
counts to your fitness, and cool down afterward. These presets do not measure or
guarantee improvement in VO₂ max. Seek professional guidance before high-intensity
training if you are unsure whether it is appropriate for you.
