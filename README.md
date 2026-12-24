# Brinth

**A free, zero-backend breathing & stillness sanctuary for iPhone.**

No accounts. No subscriptions. No tracking. No network required.

## Highlights

- **4 Sanctuary Worlds** — atmospheric fine-art backdrops (*Tidepool Dawn*, *Cedar Dusk*, *Salt Flat Moon*, *Sunlit Alcove*).
- **Living Breath Orb** — refractive sea-glass concentric rings, orbital dust particles, and fluid breath pacing.
- **4 Science-Backed Rituals** — *Coherent Flow* (5.5 · 5.5), *Box Focus* (4 · 4 · 4 · 4), *Evening 4-7-8*, and *Double Sigh* (2 + 1 · 6).
- **On-Device Procedural Soundscapes** — synthesized live with `AVAudioEngine` (*Ocean Wash*, *Soft Rain*, *Warm Drone*, *Pure Silence*).
- **Core Haptics Choreography** — gentle tactile cues you can feel with your eyes closed.
- **Stillness Timer** — distraction-free quiet timer from 1 to 60 minutes.
- **Private Local Journal & Share Cards** — streaks, 7-day rhythm chart, one-tap mood reflections, and editorial 9:16 shareable Sanctuary Cards rendered locally with `ImageRenderer`.

## Build & Deploy (Windows → GitHub Actions → TestFlight)

1. Bundle ID: `com.timspinops.brinth`
2. Configure repository secrets in GitHub:
   - `APPLE_TEAM_ID`
   - `ASC_KEY_ID`
   - `ASC_ISSUER_ID`
   - `ASC_KEY_P8_BASE64`
3. Push to `main` (runs `iOS Build & Test`), then run **Actions → Deploy to TestFlight** (or push a `v*` tag).
