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

// 12 dense, radiant, unmistakable, screenshot-worthy mathematical & cosmic sculptures!
static float3 sampleSculpture(uint chapter, uint id, float h1, float h2, float h3, float h4, float t, float evo) {
    float di = float(id);

    switch (chapter) {
        case 0: { // Spiral Galaxy (4 dense glowing arms + bright core!)
            float arms = 3.0 + floor(fmod(abs(evo), 3.0));
            if (h4 < 0.22) {
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return float3(cos(th) * r, y, sin(th) * r) * (0.24 * pow(h3, 0.7));
            }
            float armIdx = floor(h4 * arms);
            float baseAngle = (armIdx / arms) * 2.0 * PI;
            float rad = pow(h1, 0.72) * 1.15;
            float scatter = (h2 - 0.5) * (0.22 + rad * 0.24);
            float th = baseAngle + rad * 4.2 + scatter - t * 0.14;
            float thick = (h3 - 0.5) * (0.18 * exp(-rad * 1.8) + 0.05);
            return float3(cos(th) * rad, thick, sin(th) * rad);
        }

        case 1: { // Braided Torus Knot (3,2) — luminous glowing ribbon sculpture
            float p = h1 * 2.0 * PI;
            float q = 3.0, rp = 2.0;
            float R = 0.68 + 0.28 * cos(q * p);
            float3 spine = float3(R * cos(rp * p), 0.34 * sin(q * p), R * sin(rp * p));
            float th = h2 * 2.0 * PI;
            float tubeR = 0.09 + 0.06 * h3;
            return spine + float3(cos(th) * tubeR, sin(th) * tubeR, sin(th + p) * tubeR * 0.6);
        }

        case 2: { // Solar System Rings — blazing sun + 5 crisp luminous orbits + planets
            if (h4 < 0.24) {
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return float3(cos(th) * r, y, sin(th) * r) * (0.20 * pow(h3, 0.5));
            } else if (h4 < 0.86) {
                uint ringIdx = uint(h3 * 5.0) % 5u;
                float orbitR = 0.36 + float(ringIdx) * 0.18 + (h2 - 0.5) * 0.032;
                float a = h1 * 2.0 * PI + t * (0.24 / max(0.3, orbitR));
                float tilt = (float(ringIdx) - 2.0) * 0.08;
                return float3(cos(a) * orbitR, sin(a) * tilt * orbitR + (h2 - 0.5) * 0.025, sin(a) * orbitR);
            } else {
                uint pIdx = uint(h3 * 4.0) % 4u;
                float orbitR = 0.48 + float(pIdx) * 0.20;
                float a = t * (0.24 / orbitR) + float(pIdx) * 1.8 + evo;
                float3 pc = float3(cos(a) * orbitR, 0.0, sin(a) * orbitR);
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return pc + float3(cos(th) * r, y, sin(th) * r) * 0.075;
            }
        }

        case 3: { // Double Helix DNA — luminous twin ribbons + glowing rungs
            if (h4 < 0.22) {
                // Connecting rungs
                float rung = floor(h1 * 18.0) / 18.0;
                float y = rung * 1.9 - 0.95;
                float th = rung * 5.0 * PI + t * 0.18;
                float3 a = float3(cos(th) * 0.54, y, sin(th) * 0.54);
                float3 b = float3(cos(th + PI) * 0.54, y, sin(th + PI) * 0.54);
                return mix(a, b, h2) + (h3 - 0.5) * 0.025;
            }
            float strand = (h4 < 0.61) ? 0.0 : PI;
            float y = h1 * 1.9 - 0.95;
            float th = h1 * 5.0 * PI + strand + t * 0.18;
            float r = 0.54 + (h2 - 0.5) * 0.07;
            return float3(cos(th) * r, y + (h3 - 0.5) * 0.04, sin(th) * r);
        }

        case 4: { // Event Horizon — blazing accretion disk + glowing Einstein lens ring
            if (h4 < 0.62) {
                float rad = 0.42 + pow(h1, 0.80) * 0.78;
                float th = h2 * 2.0 * PI + (1.0 / max(0.3, rad)) * 0.8 + t * 0.24;
                float y = (h3 - 0.5) * (0.06 + 0.08 * (rad - 0.42));
                return float3(cos(th) * rad, y, sin(th) * rad);
            } else {
                float th = h1 * 2.0 * PI;
                float rad = 0.44 + (h2 - 0.5) * 0.09;
                return float3(cos(th) * rad, sin(th) * rad, (h3 - 0.5) * 0.08);
            }
        }

        case 5: { // Fibonacci Lotus Bloom — luminous sacred petals curving in 3D
            float petals = 6.0 + floor(fmod(abs(evo), 3.0));
            float th = h1 * 2.0 * PI;
            float layer = floor(h4 * 3.0) / 3.0;
            float r = (0.28 + 0.82 * abs(cos(th * petals * 0.5))) * (0.55 + layer * 0.48) * (0.86 + 0.14 * h2);
            float z = (layer - 0.35) * 0.55 + sin(th * petals) * 0.12 + (h3 - 0.5) * 0.06;
            return float3(cos(th) * r, sin(th) * r, z);
        }

        case 6: { // Lissajous 3D Harmonic Ribbon Cage
            float p = h1 * 2.0 * PI * 3.0;
            float3 core = float3(
                sin(3.0 * p + t * 0.12) * 0.88,
                sin(4.0 * p + 1.1) * 0.86,
                sin(5.0 * p + 0.6 + evo * 0.2) * 0.72
            );
            return core + float3(h2 - 0.5, h3 - 0.5, h4 - 0.5) * 0.07;
        }

        case 7: { // Supernova Nested Shells — 3 crisp radiant harmonic spheres
            float shell = (h4 < 0.30) ? 0.38 : ((h4 < 0.65) ? 0.74 : 1.08);
            float y = 1.0 - 2.0 * h1;
            float r = sqrt(max(0.0, 1.0 - y * y));
            float th = di * GOLDEN * 0.5 + t * 0.06;
            float3 p = float3(cos(th) * r, y, sin(th) * r) * (shell + (h2 - 0.5) * 0.06);
            return p + softFlow(p, t, evo) * 0.07;
        }

        case 8: { // Cinquefoil Star Knot (5,2) — radiant 5-lobed vortex of light
            float p = h1 * 2.0 * PI * 2.0;
            float r = (1.9 + cos(2.5 * p)) * 0.36;
            float3 spine = float3(r * cos(p), sin(2.5 * p) * 0.42, r * sin(p));
            return spine + float3(h2 - 0.5, h3 - 0.5, h4 - 0.5) * 0.10;
        }

        case 9: { // Hyperboloid Wormhole Vortex
            float y = h1 * 1.9 - 0.95;
            float r = 0.22 + abs(y) * 0.86;
            float th = h2 * 2.0 * PI + y * 3.8 + t * 0.16;
            return float3(cos(th) * r, y, sin(th) * r) + (h3 - 0.5) * 0.04;
        }

        case 10: { // 3D Rose Harmonic Sculpture
            float k = 5.0;
            float th = h1 * 2.0 * PI;
            float r = (0.18 + 0.94 * abs(sin(k * th))) * (0.75 + 0.25 * h2);
            float z = sin(k * th * 2.0) * 0.32 + (h3 - 0.5) * 0.08;
            return float3(cos(th) * r, sin(th) * r, z);
        }

        default: { // Cosmic Standing Wave Ocean
            float gx = (h1 - 0.5) * 2.15;
            float gz = (h2 - 0.5) * 2.15;
            float d = sqrt(gx * gx + gz * gz);
            float gy = sin(d * 7.5 - t * 1.1) * 0.26 * exp(-d * 0.35) + cos(gx * 3.2) * 0.08;
            return float3(gx, gy, gz) + (h3 - 0.5) * 0.04;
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

    float3 targetA = sampleSculpture(uni.formA % 12u, id, h1, h2, h3, h4, uni.time, uni.evolution);
    float3 targetB = (uni.morphBlend > 0.0001)
        ? sampleSculpture(uni.formB % 12u, id, h1, h2, h3, h4, uni.time, uni.evolution)
        : targetA;
    float3 cosmicTarget = mix(targetA, targetB, uni.morphBlend);
    float3 target = (uni.digitMorph > 0.0001)
        ? mix(cosmicTarget, digitTargets[id].xyz, uni.digitMorph)
        : cosmicTarget;

    // Smooth silky spring glide — zero jumps!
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

    // Crisp, screenshot-worthy luminous size & brightness!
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

    // Bright luminous white-hot core + lush glowing bokeh halo
    float glow = exp(-r2 * 3.8);
    float core = exp(-r2 * 16.0) * 0.85;
    float intensity = glow + core;
    return float4(in.color.rgb * intensity, in.color.a * glow);
}
