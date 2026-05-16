# OBS Setup (macOS)

This is the **manual** half of the project — only you can do it because OBS has a
GUI and uses your webcam. Read once end-to-end first, then follow.

## 1. Install OBS

Either:
- Download from https://obsproject.com/ (recommended — gets the latest stable), or
- `brew install --cask obs`

Launch it once and let it run the auto-configuration wizard. **Pick "Optimize for
streaming"**, not recording.

## 2. Create the scene

In OBS:

1. Bottom-left **Scenes** panel → click `+` → name it `cs418-p3`.
2. Bottom **Sources** panel → click `+`:
   - **Video Capture Device** → "FaceTime HD Camera" (or whatever webcam you have).
     - Resolution: **640x360** or **854x480** (low CPU load — we don't need 1080p
       to measure latency). FPS: 30.
   - **Browser** source → URL `file:///Users/rashad/Documents/university/2026_spring/cs_418/project_3/musayev_resulzade_project3/player/obs_clock.html`
     - Width 480, Height 100. Move it to a corner of the canvas (so it doesn't cover
       the webcam feed but is clearly visible).
     - This overlays a millisecond-precision wallclock onto the stream. You'll read
       this clock at playback time to compute latency.

Stretch/position the webcam to fill the canvas, and put the clock overlay
top-left.

## 3. Set the RTMP output target

`OBS > Settings > Stream`:
- **Service**: `Custom...`
- **Server**: `rtmp://localhost:1935/live`
- **Stream Key**: `test`

(This matches what our FFmpeg in the container listens for. The Docker port mapping
`-p 1935:1935` makes `localhost:1935` on your Mac equal to `rtmp://0.0.0.0:1935` in
the container.)

## 4. Encoder settings (critical — these control `keyint`)

`OBS > Settings > Output > Output Mode = Advanced > Streaming` tab:
- **Encoder**: `x264` (software). Apple VT also works; x264 gives the most
  predictable knobs.
- **Rate Control**: `CBR`. Bitrate: `2500 Kbps` (low enough to keep CPU happy).
- **Keyframe Interval**: in **seconds** — but we need to express in **frames** for
  the project (the assignment specifies keyint in frames). With 30 fps, the mapping is:

  | project's keyint (frames) | OBS keyframe interval (seconds) | corresponding seg_duration (s) |
  | ------------------------- | ------------------------------- | ------------------------------ |
  | 30                        | 1                               | 1                              |
  | 60                        | 2                               | 2                              |
  | 90                        | 3                               | 3                              |
  | 120                       | 4                               | 4                              |
  | 150                       | 5                               | 5                              |
  | 180                       | 6                               | 6                              |

  For more precision, in the **x264 Options (separated by space)** box add:
  `keyint=120 min-keyint=120 scenecut=0`
  (substituting whatever keyint the current scenario calls for).
- **CPU Usage Preset**: `veryfast` (default).
- **Profile**: `main`. **Tune**: `zerolatency`.

`OBS > Settings > Output > Streaming > Audio`:
- Bitrate: `128`.

`OBS > Settings > Video`:
- Base Resolution: `1280x720`. Output Resolution: `854x480`. Common FPS: `30`.

`OBS > Settings > Advanced`:
- **Stream Delay**: disabled (uncheck "Enable").
- **Network**: set "**Low latency mode**" if the option exists in your OBS build.

## 5. Start streaming

When ready (FFmpeg is running and listening, see below), click **Start Streaming**.

You should see "Live" indicator turn green and a bitrate readout. If it errors with
"Failed to connect to server", the FFmpeg container side isn't listening yet — see
the troubleshooting in `README.md`.

## 6. Each experiment scenario

For each scenario you'll:
1. Stop streaming in OBS (if running).
2. Adjust `Settings > Output > Streaming > Keyframe Interval` and the `keyint=` x264
   option to the new value.
3. On the Mac terminal (or wherever you run our scripts) update the FFmpeg-side
   `seg_duration` to match.
4. Restart FFmpeg in the container (the experiment script does this for you).
5. Click **Start Streaming** in OBS again.
6. Open the player at http://localhost:8080 and let it stabilize ~15 s.
7. Take 5–10 latency samples (press **R** in the player or click "Record latency
   sample"), read the OBS-overlaid time from each snapshot, fill in the input
   fields. Page computes latency = sys_time − observed_video_time.
8. Click **Export CSV** and save the values.

Repeat for all 6 scenarios in Experiment 1, then all 8 in Experiment 2.
