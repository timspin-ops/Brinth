#include <metal_stdlib>
using namespace metal;

struct Particle {
    float4 pos;       // xyz = current 3D position, w = random seed [0..1]
    float4 offset;    // xy = screen-space swish offset, z = layer [0..3], w = unused
    float4 offsetVel; // xy = screen-space swish velocity
};

struct Uniforms {
    float2 resolution;
    float2 touchPos;
    float2 touchVel;
    float time;
    float dt;
    float fill;
    float morphBlend;
    float evolution;
    float huePhase;
    float sessionSeed;
    uint isTouching;
    uint formA;
    uint formB;
    uint particleCount;
    float digitMorph;
    uint pad1;
    uint pad2;
};

struct VertexOut {
    float4 position [[position]];
    float pointSize [[point_size]];
    float4 color;
};

constant float PI = 3.14159265359;
constant float GOLDEN = 2.39996322973;

static float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

static float smoothStepVal(float e0, float e1, float x) {
    float v = clamp((x - e0) / (e1 - e0), 0.0, 1.0);
    return v * v * (3.0 - 2.0 * v);
}

static float3 paletteColor(float phase) {
    float norm = fract(phase);
    float scaled = norm * 6.0;
    int idx = int(floor(scaled)) % 6;
    float t = smoothStepVal(0.0, 1.0, fract(scaled));

    float3 c0 = float3(0.42, 0.92, 0.92); // cosmic sea-glass cyan
    float3 c1 = float3(0.56, 0.74, 1.00); // deep nebula blue
    float3 c2 = float3(0.76, 0.60, 1.00); // ethereal violet mist
    float3 c3 = float3(1.00, 0.66, 0.78); // stellar rose nebula
    float3 c4 = float3(1.00, 0.85, 0.56); // golden protostar amber
    float3 c5 = float3(0.46, 0.94, 0.76); // aurora emerald

    float3 a = c0, b = c1;
    if (idx == 0) { a = c0; b = c1; }
    else if (idx == 1) { a = c1; b = c2; }
    else if (idx == 2) { a = c2; b = c3; }
    else if (idx == 3) { a = c3; b = c4; }
    else if (idx == 4) { a = c4; b = c5; }
    else { a = c5; b = c0; }

    return mix(a, b, t);
}

// Soft organic 3D curl-like flow field so dust ALWAYS drifts amorphously like real nebula gas
static float3 nebulaDrift(float3 p, float t, float evo) {
    float f = 1.65 + 0.35 * sin(evo * 0.4);
    float dx = sin(p.y * f + t * 0.28 + evo) * cos(p.z * 1.4 - t * 0.19);
    float dy = sin(p.z * f + t * 0.24 - evo * 0.7) * cos(p.x * 1.3 + t * 0.22);
    float dz = sin(p.x * f - t * 0.21 + evo * 0.5) * cos(p.y * 1.5 + t * 0.25);
    return float3(dx, dy, dz);
}

// Sparse delicate cube/sphere echo woven softly INSIDE cosmic mist (never harsh solid lines!)
static float3 sampleSparseSacredEcho(float h1, float h2, float h3, float h4) {
    if (h4 < 0.74) {
        // 74% remains vast amorphous misty sphere dust!
        float y = 1.0 - 2.0 * h1;
        float r = sqrt(max(0.0, 1.0 - y * y));
        float th = h2 * 2.0 * PI;
        float shell = 0.55 + 0.65 * pow(h3, 0.7);
        return float3(cos(th) * r, y, sin(th) * r) * shell;
    } else {
        // Subtle whispering 12-edge cube of stardust floating softly inside the nebula
        float halfSide = 0.58;
        uint edge = uint(h3 * 12.0) % 12u;
        float s = h1 * 2.0 - 1.0;
        float3 p;
        if (edge < 4u) p = float3(s, (edge & 1u) ? 1.0 : -1.0, (edge & 2u) ? 1.0 : -1.0);
        else if (edge < 8u) { uint e = edge - 4u; p = float3((e & 1u) ? 1.0 : -1.0, s, (e & 2u) ? 1.0 : -1.0); }
        else { uint e = edge - 8u; p = float3((e & 1u) ? 1.0 : -1.0, (e & 2u) ? 1.0 : -1.0, s); }
        // Gentle scatter so it feels ethereal & misty, NOT a rigid CAD drawing
        return p * halfSide + float3(h2 - 0.5, h4 - 0.87, h1 - 0.5) * 0.08;
    }
}

// MARK: - The Story of the Universe (12 Amorphous, Flowing, Non-Repeating Cosmic Chapters)
static float3 sampleUniverseChapter(uint chapter, uint id, float h1, float h2, float h3, float h4, float t, float evo) {
    float di = float(id);

    switch (chapter) {
        case 0: { // Quantum Foam — Sparse infinite shimmering field
            float r = pow(h1, 0.45) * 1.45;
            float y = 1.0 - 2.0 * h2;
            float ring = sqrt(max(0.0, 1.0 - y * y));
            float th = h3 * 2.0 * PI + t * 0.05;
            float3 p = float3(cos(th) * ring, y, sin(th) * ring) * r;
            return p + nebulaDrift(p, t, evo) * 0.22;
        }

        case 1: { // First Light (Inflation) — Soft luminous expanding mist cloud
            float y = 1.0 - 2.0 * h1;
            float ring = sqrt(max(0.0, 1.0 - y * y));
            float th = di * GOLDEN * 0.5 + evo * 0.2;
            float rad = 0.18 + pow(h2, 0.55) * 1.12;
            float3 p = float3(cos(th) * ring, y, sin(th) * ring) * rad;
            return p + nebulaDrift(p * 1.2, t, evo) * 0.18;
        }

        case 2: { // Primordial Nebula — Vast billowing amorphous 3D clouds
            float3 seedPos = float3((h1 - 0.5) * 2.2, (h2 - 0.5) * 1.7, (h3 - 0.5) * 2.0);
            float3 flow = nebulaDrift(seedPos, t * 0.8, evo) * 0.52;
            float r = length(seedPos + flow);
            return (seedPos + flow) * (1.15 / max(0.75, r * 0.72));
        }

        case 3: { // Protostar Accretion — Warm golden gas spiraling inward to a newborn core
            float arm = h4 * 2.0 * PI;
            float rad = pow(h1, 1.15) * 1.28;
            float th = arm + (1.0 - rad) * 4.5 + t * 0.18;
            float thick = (h2 - 0.5) * (0.14 + 0.42 * (1.0 - rad * 0.6));
            float3 p = float3(cos(th) * rad, thick, sin(th) * rad);
            return p + nebulaDrift(p, t, evo) * 0.12;
        }

        case 4: { // Solar System Birth — Glowing sun core + dusty orbital rings & soft planet clusters
            if (h4 < 0.24) {
                // Soft glowing central star
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return float3(cos(th) * r, y, sin(th) * r) * (0.14 + h3 * 0.12);
            } else if (h4 < 0.90) {
                // Concentric dusty protoplanetary rings (soft & misty!)
                uint ringIdx = uint(h3 * 6.0) % 6u;
                float orbitR = 0.34 + float(ringIdx) * 0.17 + (h2 - 0.5) * 0.08;
                float speed = 0.22 / max(0.35, orbitR);
                float a = h1 * 2.0 * PI + t * speed;
                float tilt = (float(ringIdx) - 2.5) * 0.05;
                float y = (h2 - 0.5) * 0.06 + sin(a) * tilt * orbitR;
                return float3(cos(a) * orbitR, y, sin(a) * orbitR);
            } else {
                // Soft misty planet orbs drifting along the orbits
                uint pIdx = uint(h3 * 4.0) % 4u;
                float orbitR = 0.48 + float(pIdx) * 0.21;
                float a = t * (0.20 / orbitR) + float(pIdx) * 1.9 + evo;
                float3 pc = float3(cos(a) * orbitR, 0.0, sin(a) * orbitR);
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return pc + float3(cos(th) * r, y, sin(th) * r) * 0.065;
            }
        }

        case 5: { // Spiral Galaxy — Sweeping logarithmic arms + radiant core + halo stardust
            float arms = 3.0 + floor(fmod(abs(evo), 3.0));
            if (h4 < 0.16) {
                // Halo stardust enveloping the galaxy
                return sampleSparseSacredEcho(h1, h2, h3, 0.2);
            }
            float armIdx = floor(h4 * arms);
            float baseAngle = (armIdx / arms) * 2.0 * PI;
            float rad = pow(h1, 0.78) * 1.28;
            float scatter = (h2 - 0.5) * (0.48 + rad * 0.35);
            float th = baseAngle + rad * 3.8 + scatter - t * 0.10;
            float thickness = (h3 - 0.5) * (0.26 * exp(-rad * 1.6) + 0.07);
            return float3(cos(th) * rad, thickness, sin(th) * rad);
        }

        case 6: { // Cosmic Veil / Pillars Nebula — Towering billowing undulating curtains of stardust
            float ribbon = (h4 < 0.5) ? -0.45 : 0.45;
            float u = (h1 - 0.5) * 2.4;
            float v = (h2 - 0.5) * 1.6;
            float wave = sin(u * 2.6 + t * 0.25 + evo) * 0.38 + cos(v * 2.1 - t * 0.18) * 0.24;
            float3 p = float3(u * 0.92, v * 0.85, ribbon * 0.45 + wave + (h3 - 0.5) * 0.34);
            return p + nebulaDrift(p, t, evo) * 0.18;
        }

        case 7: { // Deep-Field Star Clusters — Amorphous glowing islands in dark void
            uint cIdx = uint(h4 * 5.0) % 5u;
            float ca = float(cIdx) * 1.256 + evo * 0.5;
            float3 cCenter = float3(cos(ca) * 0.62, sin(ca * 1.7) * 0.38, sin(ca) * 0.62);
            float y = 1.0 - 2.0 * h1;
            float r = sqrt(max(0.0, 1.0 - y * y));
            float th = h2 * 2.0 * PI;
            float dist = pow(h3, 1.35) * 0.52;
            float3 p = cCenter + float3(cos(th) * r, y, sin(th) * r) * dist;
            return p + nebulaDrift(p, t, evo) * 0.10;
        }

        case 8: { // Event Horizon — Swirling luminous accretion halo bending gently around a quiet dark core
            if (h4 < 0.72) {
                float rad = 0.40 + pow(h1, 0.85) * 0.92;
                float th = h2 * 2.0 * PI + (1.0 / max(0.35, rad)) * 0.7 + t * 0.22;
                float y = (h3 - 0.5) * (0.08 + 0.10 * (rad - 0.40));
                return float3(cos(th) * rad, y, sin(th) * rad);
            } else {
                // Soft vertical gravitational lens halo arching over the quiet dark center
                float th = h1 * 2.0 * PI;
                float rad = 0.44 + (h2 - 0.5) * 0.14;
                return float3(cos(th) * rad, sin(th) * rad, (h3 - 0.5) * 0.18);
            }
        }

        case 9: { // Supernova Bloom — Multi-layered glowing vapor shells drifting softly outward
            float shell = (h4 < 0.35) ? 0.46 : ((h4 < 0.72) ? 0.82 : 1.18);
            float y = 1.0 - 2.0 * h1;
            float r = sqrt(max(0.0, 1.0 - y * y));
            float th = h2 * 2.0 * PI;
            float3 base = float3(cos(th) * r, y, sin(th) * r) * (shell + (h3 - 0.5) * 0.18);
            return base + nebulaDrift(base, t, evo) * 0.24;
        }

        case 10: { // Sparse Sacred Whisper — Delicate hint of geometry dissolving inside vast mist!
            float3 p = sampleSparseSacredEcho(h1, h2, h3, h4);
            return p + nebulaDrift(p, t, evo) * 0.10;
        }

        default: { // Eternal Galactic Sea — Flowing endless stardust ocean preparing to cycle uniquely
            float gx = (h1 - 0.5) * 2.5;
            float gz = (h2 - 0.5) * 2.5;
            float gy = sin(gx * 2.2 + t * 0.25 + evo) * cos(gz * 1.9 - t * 0.20) * 0.42 + (h3 - 0.5) * 0.42;
            float3 p = float3(gx, gy, gz);
            return p + nebulaDrift(p, t, evo) * 0.16;
        }
    }
}

kernel void updateParticles(
    device Particle* particles [[buffer(0)]],
    constant Uniforms& uni [[buffer(1)]],
    device const float4* digitTargets [[buffer(2)]],
    uint id [[thread_position_in_grid]]
) {
    if (id >= uni.particleCount) return;

    Particle p = particles[id];
    float di = float(id);
    float h1 = hash11(di * 1.13);
    float h2 = hash11(di * 2.71);
    float h3 = hash11(di * 4.19);
    float h4 = hash11(di * 6.37);

    float3 targetA = sampleUniverseChapter(uni.formA % 12u, id, h1, h2, h3, h4, uni.time, uni.evolution);
    float3 targetB = (uni.morphBlend > 0.0001)
        ? sampleUniverseChapter(uni.formB % 12u, id, h1, h2, h3, h4, uni.time, uni.evolution)
        : targetA;
    float3 cosmicTarget = mix(targetA, targetB, uni.morphBlend);
    float3 target = (uni.digitMorph > 0.0001)
        ? mix(cosmicTarget, digitTargets[id].xyz, uni.digitMorph)
        : cosmicTarget;

    // Silky slow critically-damped glide — pure cosmic fluidity, zero snaps!
    float k = min(1.0, uni.dt * 2.8);
    p.pos.xyz += (target - p.pos.xyz) * k;

    // Screen-space projection for dreamy finger-hold vortex
    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.42;
    float2 center = float2(w * 0.5, h * 0.44);

    float rotWeight = 1.0 - uni.digitMorph;
    // Balanced close-up scale: never blows out into empty nothingness,
    // coalesces richly close-up on full breath IN (1.14x), softens calmly smaller on OUT (0.68x).
    float breathRadius = mix(0.68 + uni.fill * 0.46, 0.96, uni.digitMorph);
    float rotY = (uni.time * 0.09 + uni.sessionSeed) * rotWeight;
    float rotX = (0.28 + sin(uni.time * 0.08 + uni.sessionSeed) * 0.24) * rotWeight;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.18, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;
    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;
    float closeZ = mix(2.25, 1.85, uni.fill); // gently draws closer as lungs fill!
    float persp = 1.0 / max(0.36, closeZ - z2 * 0.46);
    float2 screenPos = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    // Ultra-soft hold-while-touching vortex; slow dreamy return on lift
    float swishSpring = (uni.isTouching != 0) ? 0.26 : 1.15;
    float damping = exp(((uni.isTouching != 0) ? -2.0 : -3.0) * uni.dt);

    if (uni.isTouching != 0) {
        float2 diff = screenPos - uni.touchPos;
        float distSq = dot(diff, diff);
        float rad = 152.0;
        if (distSq < rad * rad) {
            float dist = max(8.0, sqrt(distSq));
            float falloff = 1.0 - (dist / rad);
            float push = falloff * falloff * 1650.0 * uni.dt;
            float2 dir = diff / dist;
            float2 tangent = float2(-dir.y, dir.x);
            p.offsetVel.xy += dir * push + tangent * (push * 0.42) + uni.touchVel * (falloff * 0.42);
        }
    }

    p.offsetVel.xy += -p.offset.xy * swishSpring * uni.dt;
    p.offsetVel.xy *= damping;
    p.offset.xy += p.offsetVel.xy * uni.dt;

    particles[id] = p;
}

vertex VertexOut vertexParticles(
    device const Particle* particles [[buffer(0)]],
    constant Uniforms& uni [[buffer(1)]],
    uint id [[vertex_id]]
) {
    VertexOut out;
    Particle p = particles[id];

    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.42;
    float2 center = float2(w * 0.5, h * 0.44);

    float rotWeight = 1.0 - uni.digitMorph;
    float breathRadius = mix(0.68 + uni.fill * 0.46, 0.96, uni.digitMorph);
    float rotY = (uni.time * 0.09 + uni.sessionSeed) * rotWeight;
    float rotX = (0.28 + sin(uni.time * 0.08 + uni.sessionSeed) * 0.24) * rotWeight;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.18, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;

    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;

    float closeZ = mix(2.25, 1.85, uni.fill); // gently draws closer as lungs fill!
    float persp = 1.0 / max(0.36, closeZ - z2 * 0.46);
    float2 screenPt = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    float2 ndc = float2(
        (screenPt.x / w) * 2.0 - 1.0,
        1.0 - (screenPt.y / h) * 2.0
    );

    float depth = clamp((z2 + 1.4) / 2.8, 0.0, 1.0);
    // Lush radial color gradient: warm glowing starlight core -> cool ethereal outer nebula!
    float radial = clamp(length(p.pos.xyz) * 0.42, 0.0, 1.0);
    float3 col = paletteColor(uni.huePhase + radial * 0.26 + p.pos.w * 0.08 + uni.fill * 0.05);
    if (id % 9 == 0) {
        col = mix(col, float3(1.0), 0.78);
    }

    float ptSize = (layer < 2.5)
        ? (3.6 + depth * 6.0) * (0.86 + uni.fill * 0.46)
        : (8.5 + depth * 13.0);

    float alpha = (layer < 2.5)
        ? (0.16 + depth * 0.28) * (0.64 + uni.fill * 0.36)
        : (0.022 + depth * 0.044);

    out.position = float4(ndc, 0.0, 1.0);
    out.pointSize = ptSize;
    out.color = float4(col, alpha);
    return out;
}

fragment float4 fragmentParticles(
    VertexOut in [[stage_in]],
    float2 pointCoord [[point_coord]]
) {
    float2 uv = pointCoord * 2.0 - 1.0;
    float r2 = dot(uv, uv);
    if (r2 > 1.0) discard_fragment();

    float glow = exp(-r2 * 4.2);
    float core = exp(-r2 * 18.0) * 0.58;
    float intensity = glow + core;
    return float4(in.color.rgb * intensity, in.color.a * glow);
}
