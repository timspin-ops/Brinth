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

    float3 c0 = float3(0.38, 0.98, 0.92); // radiant sea-glass cyan
    float3 c1 = float3(0.50, 0.78, 1.00); // luminous sky blue
    float3 c2 = float3(0.76, 0.56, 1.00); // vivid opal violet
    float3 c3 = float3(1.00, 0.62, 0.80); // warm nebula rose
    float3 c4 = float3(1.00, 0.86, 0.48); // glowing golden starlight
    float3 c5 = float3(0.42, 0.98, 0.72); // bright aurora emerald

    float3 a = c0, b = c1;
    if (idx == 0) { a = c0; b = c1; }
    else if (idx == 1) { a = c1; b = c2; }
    else if (idx == 2) { a = c2; b = c3; }
    else if (idx == 3) { a = c3; b = c4; }
    else if (idx == 4) { a = c4; b = c5; }
    else { a = c5; b = c0; }

    return mix(a, b, t);
}

static float3 softFlow(float3 p, float t, float evo) {
    float f = 1.5;
    return float3(
        sin(p.y * f + t * 0.30 + evo) * cos(p.z * 1.2 - t * 0.22),
        sin(p.z * f + t * 0.26 - evo * 0.6) * cos(p.x * 1.3 + t * 0.24),
        sin(p.x * f - t * 0.22 + evo * 0.4) * cos(p.y * 1.4 + t * 0.26)
    );
}

// 12 sculptural families × 10 genuinely distinct topological variants = 120 unique sculptures!
static float3 sampleSculpture120(uint formID, uint id, float h1, float h2, float h3, float h4, float t, float evo) {
    float di = float(id);
    uint family = formID % 12u;
    uint v = (formID / 12u) % 10u;
    float vf = float(v);

    switch (family) {
        case 0: { // Spiral Galaxies (2–8 arms, barred, tight, open, twin-disc!)
            const float armCounts[10] = { 2, 3, 4, 5, 6, 7, 8, 2, 4, 6 };
            float arms = armCounts[v];
            float tight = 2.6 + vf * 0.36;
            if (h4 < 0.20) {
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return float3(cos(th) * r, y, sin(th) * r) * (0.22 * pow(h3, 0.7));
            }
            float armIdx = floor(h4 * arms);
            float baseAngle = (armIdx / arms) * 2.0 * PI;
            float rad = pow(h1, 0.72) * 1.18;
            float scatter = (h2 - 0.5) * (0.20 + rad * 0.24);
            float th = baseAngle + rad * tight + scatter - t * 0.14;
            float thick = (h3 - 0.5) * (0.18 * exp(-rad * 1.7) + 0.05);
            float3 p = float3(cos(th) * rad, thick, sin(th) * rad);
            if (v >= 7u) { // Twin intersecting galactic discs!
                float signY = (id % 2 == 0) ? 0.55 : -0.55;
                p = float3(p.x, p.y * cos(signY) - p.z * sin(signY), p.y * sin(signY) + p.z * cos(signY));
            }
            return p;
        }

        case 1: { // 10 Distinct Braided (p, q) Torus Knots!
            const float pqA[10] = { 2, 2, 2, 3, 3, 3, 4, 4, 5, 5 };
            const float pqB[10] = { 3, 5, 7, 4, 5, 7, 5, 7, 6, 7 };
            float pAng = h1 * 2.0 * PI;
            float rp = pqA[v];
            float q = pqB[v];
            float R = 0.66 + 0.30 * cos(q * pAng);
            float3 spine = float3(R * cos(rp * pAng), 0.36 * sin(q * pAng), R * sin(rp * pAng));
            float th = h2 * 2.0 * PI;
            float tubeR = 0.075 + 0.05 * h3;
            return spine + float3(cos(th) * tubeR, sin(th) * tubeR, sin(th + pAng) * tubeR * 0.6);
        }

        case 2: { // Solar Systems (3–8 orbits, binary stars, tilted rings!)
            uint ringCount = 3u + (v % 6u);
            bool binary = (v >= 6u);
            if (h4 < 0.22) {
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                float3 offset = binary ? float3((id % 2 == 0) ? -0.18 : 0.18, 0.0, 0.0) : float3(0.0);
                return offset + float3(cos(th) * r, y, sin(th) * r) * ((binary ? 0.13 : 0.20) * pow(h3, 0.5));
            } else if (h4 < 0.86) {
                uint ringIdx = uint(h3 * float(ringCount)) % ringCount;
                float orbitR = 0.32 + float(ringIdx) * (0.86 / float(ringCount)) + (h2 - 0.5) * 0.028;
                float a = h1 * 2.0 * PI + t * (0.24 / max(0.3, orbitR));
                float ecc = (v % 2 == 0) ? 1.0 : 0.78;
                float tilt = (float(ringIdx) - float(ringCount) * 0.5) * 0.10;
                return float3(cos(a) * orbitR, sin(a) * tilt * orbitR + (h2 - 0.5) * 0.025, sin(a) * orbitR * ecc);
            } else {
                uint pIdx = uint(h3 * 4.0) % 4u;
                float orbitR = 0.44 + float(pIdx) * 0.21;
                float a = t * (0.24 / orbitR) + float(pIdx) * 1.8 + vf * 0.6;
                float3 pc = float3(cos(a) * orbitR, 0.0, sin(a) * orbitR);
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return pc + float3(cos(th) * r, y, sin(th) * r) * 0.075;
            }
        }

        case 3: { // Multi-Strand Helices (2, 3, 4 strands, straight & ring-bent!)
            float strands = 2.0 + float(v % 3u);
            float twist = (3.5 + float(v % 5u) * 1.1) * PI;
            if (v >= 7u) { // Closed circular DNA ring!
                float a = h1 * 2.0 * PI;
                float sIdx = floor(h4 * strands);
                float ph = a * (3.0 + vf * 0.3) + (sIdx / strands) * 2.0 * PI + t * 0.22;
                float R = 0.76 + 0.22 * cos(ph);
                return float3(R * cos(a), 0.22 * sin(ph), R * sin(a)) + (h2 - 0.5) * 0.04;
            }
            if (h4 < 0.20) {
                float rung = floor(h1 * 18.0) / 18.0;
                float y = rung * 1.9 - 0.95;
                float th = rung * twist + t * 0.18;
                float3 a = float3(cos(th) * 0.54, y, sin(th) * 0.54);
                float3 b = float3(cos(th + PI) * 0.54, y, sin(th + PI) * 0.54);
                return mix(a, b, h2) + (h3 - 0.5) * 0.025;
            }
            float sIdx = floor(h4 * strands);
            float strandOff = (sIdx / strands) * 2.0 * PI;
            float y = h1 * 1.9 - 0.95;
            float th = h1 * twist + strandOff + t * 0.18;
            float r = 0.54 + (h2 - 0.5) * 0.06;
            return float3(cos(th) * r, y + (h3 - 0.5) * 0.04, sin(th) * r);
        }

        case 4: { // Event Horizons (polar jets, double Einstein rings, tilted accretion!)
            bool jets = (v >= 5u);
            if (jets && h4 > 0.84) {
                float dir = (id % 2 == 0) ? 1.0 : -1.0;
                float jy = dir * (0.28 + h1 * 0.88);
                float jr = 0.04 + abs(jy) * 0.14 * h2;
                float jt = h3 * 2.0 * PI;
                return float3(cos(jt) * jr, jy, sin(jt) * jr);
            }
            if (h4 < 0.60) {
                float rad = 0.40 + pow(h1, 0.80) * 0.80;
                float th = h2 * 2.0 * PI + (1.0 / max(0.3, rad)) * (0.7 + vf * 0.15) + t * 0.24;
                float y = (h3 - 0.5) * (0.06 + 0.08 * (rad - 0.40));
                return float3(cos(th) * rad, y, sin(th) * rad);
            } else {
                float th = h1 * 2.0 * PI;
                float rad = 0.44 + (h2 - 0.5) * 0.09;
                float tilt = (v % 3 == 0) ? 0.0 : ((id % 2 == 0) ? 0.48 : -0.48);
                float3 p = float3(cos(th) * rad, sin(th) * rad, (h3 - 0.5) * 0.07);
                return float3(p.x * cos(tilt) - p.z * sin(tilt), p.y, p.x * sin(tilt) + p.z * cos(tilt));
            }
        }

        case 5: { // Fibonacci Lotus Blooms (3–16 petals across 2–5 3D layers!)
            const float petalSet[10] = { 3, 4, 5, 6, 7, 8, 9, 10, 12, 16 };
            float petals = petalSet[v];
            float layers = 2.0 + float(v % 4u);
            float th = h1 * 2.0 * PI;
            float layer = floor(h4 * layers) / layers;
            float r = (0.26 + 0.84 * abs(cos(th * petals * 0.5))) * (0.52 + layer * 0.50) * (0.88 + 0.12 * h2);
            float z = (layer - 0.35) * 0.58 + sin(th * petals) * 0.12 + (h3 - 0.5) * 0.05;
            return float3(cos(th) * r, sin(th) * r, z);
        }

        case 6: { // 10 Distinct 3D Lissajous Harmonic Cages!
            const float3 freqs[10] = {
                float3(2,3,4), float3(3,4,5), float3(3,5,7), float3(4,5,6), float3(5,6,7),
                float3(2,5,7), float3(3,4,7), float3(4,7,9), float3(5,7,8), float3(2,3,7)
            };
            float3 f = freqs[v];
            float p = h1 * 2.0 * PI * 3.0;
            float3 core = float3(
                sin(f.x * p + t * 0.12) * 0.88,
                sin(f.y * p + 1.1) * 0.86,
                sin(f.z * p + 0.6 + evo * 0.2) * 0.72
            );
            return core + float3(h2 - 0.5, h3 - 0.5, h4 - 0.5) * 0.065;
        }

        case 7: { // Supernova Nested Shells & Bipolar Nebulae!
            uint shells = 2u + (v % 4u);
            float sIdx = floor(h4 * float(shells));
            float shell = 0.32 + (sIdx / max(1.0, float(shells - 1u))) * 0.78;
            float y = 1.0 - 2.0 * h1;
            float r = sqrt(max(0.0, 1.0 - y * y));
            float th = di * GOLDEN * 0.5 + t * 0.06;
            float stretch = (v >= 6u) ? (1.0 + 0.55 * y * y) : 1.0;
            float3 p = float3(cos(th) * r * stretch, y * (v >= 6u ? 1.15 : 1.0), sin(th) * r * stretch) * (shell + (h2 - 0.5) * 0.05);
            return p + softFlow(p, t, evo) * 0.06;
        }

        case 8: { // Star Knots (3–12 lobes!)
            float lobes = 1.5 + vf * 0.5;
            float p = h1 * 2.0 * PI * 2.0;
            float r = (1.85 + cos(lobes * p)) * 0.35;
            float3 spine = float3(r * cos(p), sin(lobes * p) * 0.44, r * sin(p));
            return spine + float3(h2 - 0.5, h3 - 0.5, h4 - 0.5) * 0.09;
        }

        case 9: { // Hyperboloid Wormhole Vortices (narrow, wide, double-ruled, goblet!)
            float y = h1 * 1.9 - 0.95;
            float waist = 0.14 + float(v % 4u) * 0.10;
            float flare = 0.60 + float(v % 3u) * 0.22;
            float r = waist + pow(abs(y), 0.9 + float(v % 2u) * 0.4) * flare;
            float twist = (v >= 5u) ? -3.8 : 3.8;
            float th = h2 * 2.0 * PI + y * twist + t * 0.16;
            return float3(cos(th) * r, y, sin(th) * r) + (h3 - 0.5) * 0.035;
        }

        case 10: { // 10 Distinct 3D Rose Harmonic Curves (k = n/d)!
            const float ks[10] = { 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 1.5, 2.5, 3.5, 7.0 / 3.0 };
            float k = ks[v];
            float th = h1 * 2.0 * PI * ((v >= 6u) ? 3.0 : 1.0);
            float r = (0.16 + 0.94 * abs(sin(k * th))) * (0.76 + 0.24 * h2);
            float z = sin(k * th * 2.0) * 0.34 + (h3 - 0.5) * 0.07;
            return float3(cos(th) * r, sin(th) * r, z);
        }

        default: { // 10 Chladni / Standing Wave Cymatic Oceans!
            float gx = (h1 - 0.5) * 2.15;
            float gz = (h2 - 0.5) * 2.15;
            float d = sqrt(gx * gx + gz * gz);
            float freq = 5.0 + float(v % 5u) * 2.0;
            float gy;
            if (v < 5u) {
                gy = sin(d * freq - t * 1.1) * 0.26 * exp(-d * 0.32);
            } else {
                float m = 2.0 + float(v - 5u);
                float n = 3.0 + float((v - 5u) % 3u);
                gy = (sin(m * PI * gx * 0.5) * sin(n * PI * gz * 0.5) - cos(n * PI * gx * 0.5) * cos(m * PI * gz * 0.5)) * 0.22;
            }
            return float3(gx, gy, gz) + (h3 - 0.5) * 0.03;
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

    float3 targetA = sampleSculpture120(uni.formA % 120u, id, h1, h2, h3, h4, uni.time, uni.evolution);
    float3 targetB = (uni.morphBlend > 0.0001)
        ? sampleSculpture120(uni.formB % 120u, id, h1, h2, h3, h4, uni.time, uni.evolution)
        : targetA;
    float3 cosmicTarget = mix(targetA, targetB, uni.morphBlend);
    float3 target = (uni.digitMorph > 0.0001)
        ? mix(cosmicTarget, digitTargets[id].xyz, uni.digitMorph)
        : cosmicTarget;

    float k = min(1.0, uni.dt * 4.2);
    p.pos.xyz += (target - p.pos.xyz) * k;

    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.42;
    float2 center = float2(w * 0.5, h * 0.44);

    float rotWeight = 1.0 - uni.digitMorph;
    float breathRadius = mix(0.70 + uni.fill * 0.42, 0.96, uni.digitMorph);
    float rotY = (uni.time * 0.14 + uni.sessionSeed) * rotWeight;
    float rotX = (0.30 + sin(uni.time * 0.12 + uni.sessionSeed) * 0.22) * rotWeight;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.14, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;
    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;
    float closeZ = mix(2.22, 1.84, uni.fill);
    float persp = 1.0 / max(0.36, closeZ - z2 * 0.46);
    float2 screenPos = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    float swishSpring = (uni.isTouching != 0) ? 0.26 : 1.15;
    float damping = exp(((uni.isTouching != 0) ? -2.0 : -3.0) * uni.dt);

    if (uni.isTouching != 0) {
        float2 diff = screenPos - uni.touchPos;
        float distSq = dot(diff, diff);
        float rad = 152.0;
        if (distSq < rad * rad) {
            float dist = max(8.0, sqrt(distSq));
            float falloff = 1.0 - (dist / rad);
            float push = falloff * falloff * 1750.0 * uni.dt;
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
    float breathRadius = mix(0.70 + uni.fill * 0.42, 0.96, uni.digitMorph);
    float rotY = (uni.time * 0.14 + uni.sessionSeed) * rotWeight;
    float rotX = (0.30 + sin(uni.time * 0.12 + uni.sessionSeed) * 0.22) * rotWeight;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.14, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;

    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;

    float closeZ = mix(2.22, 1.84, uni.fill);
    float persp = 1.0 / max(0.36, closeZ - z2 * 0.46);
    float2 screenPt = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    float2 ndc = float2(
        (screenPt.x / w) * 2.0 - 1.0,
        1.0 - (screenPt.y / h) * 2.0
    );

    float depth = clamp((z2 + 1.3) / 2.6, 0.0, 1.0);
    float radial = clamp(length(p.pos.xyz) * 0.44, 0.0, 1.0);
    float3 col = paletteColor(uni.huePhase + radial * 0.28 + p.pos.w * 0.08 + uni.fill * 0.06);
    if (id % 8 == 0) {
        col = mix(col, float3(1.0), 0.85);
    }

    float ptSize = (layer < 2.5)
        ? (4.4 + depth * 6.8) * (0.90 + uni.fill * 0.42)
        : (9.5 + depth * 14.0);

    float alpha = (layer < 2.5)
        ? (0.28 + depth * 0.42) * (0.76 + uni.fill * 0.24)
        : (0.045 + depth * 0.075);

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

    float glow = exp(-r2 * 3.8);
    float core = exp(-r2 * 16.0) * 0.85;
    float intensity = glow + core;
    return float4(in.color.rgb * intensity, in.color.a * glow);
}
