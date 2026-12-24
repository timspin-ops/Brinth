# Brinth — App Store Connect & Launch Kit

## 1. App Store Connect Metadata (Ready to Paste)

- **App Name:** `Brinth`
- **Subtitle:** `Breath & Stillness Sanctuary`
- **Bundle ID:** `com.timspinops.brinth`
- **SKU:** `brinth-ios-001`
- **Category:** Health & Fitness (Secondary: Lifestyle)
- **Price:** Free (no IAP, no subscriptions, no ads, no tracking)

### Promotional Text
Quiet your nervous system inside four atmospheric worlds with live-synthesized soundscapes, tactile Core Haptics, and zero subscriptions.

### Description
Brinth is a serene, free-forever breathing and stillness sanctuary designed exclusively for iPhone.

Every session happens inside one of four quiet atmospheric worlds — Tidepool Dawn, Cedar Dusk, Salt Flat Moon, and Sunlit Alcove — with a living refractive breath orb that responds smoothly to your rhythm.

• Four Science-Backed Rituals: Coherent Flow (5.5 · 5.5), Box Focus (4 · 4 · 4 · 4), Evening 4-7-8, and the Double Sigh (2 + 1 · 6)
• Procedural Soundscapes: Ocean Wash, Soft Rain, Warm Lydian Drone, and Pure Silence — synthesized live on device so it works anywhere, even on airplane mode
• Eyes-Closed Haptics: Subtle Core Haptics cues guide every inhale, hold, and exhale without looking at the screen
• Stillness Timer: Unstructured quiet time from 1 to 60 minutes
• Private Local Journal: Track your streak, 7-day rhythm, mood reflections, and one-line notes — stored strictly on your iPhone
• Shareable Sanctuary Cards: Export minimal editorial 9:16 cards of your calm moments

No accounts. No backend. No paywalls. Just one breath at a time.

### Keywords
breathing,breathwork,calm,mindfulness,box breathing,4-7-8,haptics,timer,ambient,soundscape,sleep,focus,stillness,free,offline

## 2. TestFlight Checklist

1. Create GitHub repository **`timspin-ops/Brinth`** (public or private) and push `main`.
2. In **GitHub → Settings → Secrets and variables → Actions**, add:
   - `APPLE_TEAM_ID`
   - `ASC_KEY_ID`
   - `ASC_ISSUER_ID`
   - `ASC_KEY_P8_BASE64`
   *(Reuse the exact same values you used for `ReverbRooms` / `Lidar-Scanner`!)*
3. In **Apple Developer → Certificates, Identifiers & Profiles → Identifiers → +**, register Explicit App ID:
   - `com.timspinops.brinth`
4. In **App Store Connect → Apps → + → New App**:
   - Name: `Brinth`
   - Bundle ID: `com.timspinops.brinth`
   - SKU: `brinth-ios-001`
5. In **GitHub → Actions → Deploy to TestFlight → Run workflow** (or push tag `v1.0.0`).
6. Open **TestFlight** on your iPhone — **Brinth** appears in ~5 minutes!
