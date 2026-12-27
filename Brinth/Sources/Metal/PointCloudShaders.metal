#include <metal_stdlib>
using namespace metal;

struct Particle {
    float4 pos;       // xyz = current 3D sacred position, w = random seed [0..1]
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
    uint pad0;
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

    float3 c0 = float3(0.42, 0.96, 0.88); // luminous sea-glass cyan
    float3 c1 = float3(0.54, 0.80, 1.00); // glacier sky
    float3 c2 = float3(0.76, 0.64, 1.00); // opal lavender
    float3 c3 = float3(1.00, 0.66, 0.82); // twilight rose
    float3 c4 = float3(1.00, 0.86, 0.54); // champagne gold
    float3 c5 = float3(0.44, 0.96, 0.72); // aurora emerald

    float3 a = c0, b = c1;
    if (idx == 0) { a = c0; b = c1; }
    else if (idx == 1) { a = c1; b = c2; }
    else if (idx == 2) { a = c2; b = c3; }
    else if (idx == 3) { a = c3; b = c4; }
    else if (idx == 4) { a = c4; b = c5; }
    else { a = c5; b = c0; }

    return mix(a, b, t);
}

// 24 distinct recognizable 3D sacred geometric forms running at full GPU parallelism
static float3 sampleSacredForm(uint form, uint id, uint count, float u, float t, float evo) {
    float di = float(id);
    float angle = u * 2.0 * PI;
    float h1 = hash11(di * 1.13);
    float h2 = hash11(di * 2.71);
    float h3 = hash11(di * 4.19);

    switch (form) {
        case 0: { // Seed Sphere
            float y = 1.0 - 2.0 * u;
            float r = sqrt(max(0.0, 1.0 - y * y));
            float th = di * GOLDEN;
            return float3(cos(th) * r, y, sin(th) * r);
        }
        case 1: { // Lotus Mandala
            float petals = 6.0;
            float ring = float((id % 5) + 1) / 5.0;
            float r = ring * (0.56 + 0.54 * abs(cos(angle * petals * 0.5)));
            return float3(cos(angle) * r, sin(angle) * r, (ring - 0.5) * 0.36);
        }
        case 2: { // Double Helix
            float strand = (id % 2 == 0) ? 0.0 : PI;
            float y = u * 2.1 - 1.05;
            float th = u * 6.0 * PI + strand + evo * 0.35;
            float r = 0.54 + (h1 - 0.5) * 0.07;
            return float3(cos(th) * r, y, sin(th) * r);
        }
        case 3: { // Torus Vortex
            float a = h1 * 2.0 * PI;
            float b = h2 * 2.0 * PI;
            float R = 0.78;
            float r = 0.34 + 0.04 * sin(a * 4.0 + evo);
            return float3((R + r * cos(b)) * cos(a), r * sin(b), (R + r * cos(b)) * sin(a));
        }
        case 4: { // Flower of Life
            int ringIdx = int(id % 7);
            float p = h1 * 2.0 * PI;
            float cx = (ringIdx == 0) ? 0.0 : cos(float(ringIdx - 1) * PI / 3.0) * 0.48;
            float cy = (ringIdx == 0) ? 0.0 : sin(float(ringIdx - 1) * PI / 3.0) * 0.48;
            return float3(cx + cos(p) * 0.48, cy + sin(p) * 0.48, sin(float(ringIdx)) * 0.14);
        }
        case 5: { // Galaxy Spiral
            float arm = float(id % 4) * (PI * 0.5);
            float rad = pow(h1, 0.72) * 1.18;
            float th = arm + rad * 3.4 + (h2 - 0.5) * 0.24;
            return float3(cos(th) * rad, (h3 - 0.5) * 0.16 * (1.0 - rad * 0.5), sin(th) * rad);
        }
        case 6: { // Infinity Gate (3D Lemniscate)
            float p = u * 2.0 * PI * 2.0;
            float denom = 1.0 + sin(p) * sin(p);
            float spread = (h1 - 0.5) * 0.14;
            return float3((cos(p) / denom) * 1.18, (sin(p) * cos(p) / denom) * 0.88 + spread, sin(p * 2.0) * 0.32 + (h2 - 0.5) * 0.12);
        }
        case 7: { // Star Merkaba
            float sign = (id % 2 == 0) ? 1.0 : -1.0;
            int face = int(id % 4);
            float s1 = 1.0 - sqrt(h1);
            float s2 = sqrt(h1) * (1.0 - h2);
            float s3 = sqrt(h1) * h2;
            float3 v[4] = {
                float3( 1.0,  sign,  1.0),
                float3(-1.0,  sign, -1.0),
                float3(-1.0, -sign,  1.0),
                float3( 1.0, -sign, -1.0)
            };
            float3 p = (v[face] * s1 + v[(face + 1) % 4] * s2 + v[(face + 2) % 4] * s3) * 0.62;
            return p;
        }
        case 8: { // Rose Harmonic 5
            float k = 5.0;
            float p = h1 * 2.0 * PI;
            float r = (0.24 + 0.86 * abs(sin(k * p))) * (0.90 + 0.10 * h2);
            return float3(cos(p) * r, sin(p) * r, sin(k * p) * 0.22);
        }
        case 9: { // Atomic Orbital Shells
            int shell = int(id % 3);
            float a = h1 * 2.0 * PI;
            float r = 0.88 + (h2 - 0.5) * 0.06;
            float x0 = cos(a) * r;
            float y0 = sin(a) * r * 0.34;
            float tilt = float(shell) * (PI / 3.0);
            return float3(x0 * cos(tilt) - y0 * sin(tilt), x0 * sin(tilt) + y0 * cos(tilt), sin(a) * r * 0.72);
        }
        case 10: { // Apex Pyramid
            float level = pow(h1, 0.58);
            int edge = int(id % 4);
            float sidePos = h2 * 2.0 - 1.0;
            float r = level * 0.92;
            float px = 0.0, pz = 0.0;
            if (edge == 0) { px = sidePos * r; pz = -r; }
            else if (edge == 1) { px = r; pz = sidePos * r; }
            else if (edge == 2) { px = sidePos * r; pz = r; }
            else { px = -r; pz = sidePos * r; }
            return float3(px, level * 1.4 - 0.7, pz);
        }
        case 11: { // Trefoil Knot
            float p = u * 2.0 * PI * 2.0;
            float jr = (h1 - 0.5) * 0.09;
            return float3((sin(p) + 2.0 * sin(2.0 * p)) * 0.34 + jr, (cos(p) - 2.0 * cos(2.0 * p)) * 0.34, (-sin(3.0 * p)) * 0.42 + (h2 - 0.5) * 0.08);
        }
        case 12: { // Mobius Ribbon
            float a = h1 * 2.0 * PI;
            float w = (h2 - 0.5) * 0.58;
            float R = 0.78;
            return float3((R + w * cos(a * 0.5)) * cos(a), w * sin(a * 0.5) * 1.25, (R + w * cos(a * 0.5)) * sin(a));
        }
        case 13: { // Solar Rays
            float ray = float(id % 16) / 16.0 * 2.0 * PI;
            float r = 0.14 + h1 * 1.04;
            return float3(cos(ray) * r, sin(ray) * r, sin(ray * 4.0) * 0.18 * r);
        }
        case 14: { // Time Vortex (Hourglass)
            float y = h1 * 1.9 - 0.95;
            float r = 0.20 + abs(y) * 0.84;
            float th = h2 * 2.0 * PI + y * 3.0;
            return float3(cos(th) * r, y, sin(th) * r);
        }
        case 15: { // Petal Bloom
            float petals = 8.0;
            float rad = pow(h1, 0.75) * 1.12;
            float th = h2 * 2.0 * PI;
            float mod = 0.70 + 0.30 * cos(th * petals + rad * 2.5);
            return float3(cos(th) * rad * mod, sin(th) * rad * mod, (h1 - 0.5) * 0.42);
        }
        case 16: { // Crystal Octahedron
            float sx = (id % 2 == 0) ? 1.0 : -1.0;
            float sy = ((id / 2) % 2 == 0) ? 1.0 : -1.0;
            float sz = ((id / 4) % 2 == 0) ? 1.0 : -1.0;
            float s = max(0.001, h1 + h2 + h3);
            return float3((h1 / s) * sx * 0.98, (h2 / s) * sy * 0.98, (h3 / s) * sz * 0.98);
        }
        case 17: { // Cinquefoil Star Knot
            float p = u * 2.0 * PI * 2.0;
            float r = (2.0 + cos(2.5 * p)) * 0.32;
            return float3(r * cos(p) + (h1 - 0.5) * 0.06, sin(2.5 * p) * 0.36, r * sin(p) + (h2 - 0.5) * 0.06);
        }
        case 18: { // Crown Wave
            float th = h1 * 2.0 * PI;
            float r = 0.84 + 0.18 * cos(th * 6.0) + (h2 - 0.5) * 0.08;
            return float3(cos(th) * r, sin(th * 6.0) * 0.34, sin(th) * r);
        }
        case 19: { // Supernova Shells
            float shell = float((id % 3) + 1) / 3.0;
            float y = 1.0 - 2.0 * h1;
            float r = sqrt(max(0.0, 1.0 - y * y)) * (0.34 + shell * 0.74);
            float th = h2 * 2.0 * PI;
            return float3(cos(th) * r, y * (0.34 + shell * 0.74), sin(th) * r);
        }
        case 20: { // Standing Ripple Waves
            float rad = sqrt(h1) * 1.16;
            float th = h2 * 2.0 * PI;
            return float3(cos(th) * rad, sin(rad * 11.0 - t * 1.4) * 0.22, sin(th) * rad);
        }
        case 21: { // Metatron Ring
            float ring = float(id % 12) / 12.0 * 2.0 * PI;
            float rad = 0.20 + h1 * 0.94;
            return float3(cos(ring) * rad, sin(ring) * rad, cos(rad * 6.0) * 0.22);
        }
        case 22: { // Lissajous Cage
            float p = u * 12.0 * PI;
            return float3(sin(3.0 * p) * 0.88, sin(4.0 * p + 1.2) * 0.88, sin(5.0 * p + 0.6) * 0.72);
        }
        case 23: { // Honeycomb Lattice
            float gx = (h1 - 0.5) * 2.2;
            float gz = (h2 - 0.5) * 2.0;
            float gy = sin(sqrt(gx * gx + gz * gz) * 5.0 - t * 0.9) * 0.14;
            return float3(gx, gy, gz);
        }
        case 24: { // 4D Hypercube (Tesseract) rotating through W-axis!
            // 16 vertices of a 4D hypercube, edges connect vertices differing in 1 bit
            uint edgeIdx = id % 32;
            uint v0 = 0, v1 = 0;
            uint axis = edgeIdx / 8;
            uint rem = edgeIdx % 8;
            // Insert 0/1 at bit position `axis`
            uint maskLow = (1u << axis) - 1u;
            v0 = ((rem & ~maskLow) << 1) | (rem & maskLow);
            v1 = v0 | (1u << axis);

            float4 p0 = float4((v0 & 1u) ? 1.0 : -1.0, (v0 & 2u) ? 1.0 : -1.0, (v0 & 4u) ? 1.0 : -1.0, (v0 & 8u) ? 1.0 : -1.0);
            float4 p1 = float4((v1 & 1u) ? 1.0 : -1.0, (v1 & 2u) ? 1.0 : -1.0, (v1 & 4u) ? 1.0 : -1.0, (v1 & 8u) ? 1.0 : -1.0);
            float4 p4 = mix(p0, p1, h1);

            // Smooth 4D rotation in XW and ZW planes!
            float a = t * 0.42;
            float c = cos(a), s = sin(a);
            float nx = p4.x * c - p4.w * s;
            float nw = p4.x * s + p4.w * c;
            p4.x = nx; p4.w = nw;

            float b = t * 0.28 + evo * 0.5;
            float cb = cos(b), sb = sin(b);
            float nz = p4.z * cb - p4.w * sb;
            nw = p4.z * sb + p4.w * cb;
            p4.z = nz; p4.w = nw;

            float wProj = 1.65 / max(0.65, 2.55 - p4.w * 0.68);
            return p4.xyz * wProj * 0.68;
        }
        case 25: { // Cube inside Sphere
            if (id % 2 == 0) {
                // Wireframe cube (12 edges)
                uint edge = id % 12;
                float s = h1 * 2.0 - 1.0;
                float3 p = float3(0.0);
                if (edge < 4) {
                    p = float3(s, (edge & 1u) ? 1.0 : -1.0, (edge & 2u) ? 1.0 : -1.0);
                } else if (edge < 8) {
                    uint e = edge - 4;
                    p = float3((e & 1u) ? 1.0 : -1.0, s, (e & 2u) ? 1.0 : -1.0);
                } else {
                    uint e = edge - 8;
                    p = float3((e & 1u) ? 1.0 : -1.0, (e & 2u) ? 1.0 : -1.0, s);
                }
                return p * 0.58;
            } else {
                // Outer celestial sphere
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return float3(cos(th) * r, y, sin(th) * r) * 1.08;
            }
        }
        case 26: { // Inner Cube inside Pyramid
            if (id % 5 < 2) {
                // Floating inner wireframe cube
                uint edge = id % 12;
                float s = h1 * 2.0 - 1.0;
                float3 p = float3(0.0);
                if (edge < 4) p = float3(s, (edge & 1u) ? 1.0 : -1.0, (edge & 2u) ? 1.0 : -1.0);
                else if (edge < 8) { uint e = edge - 4; p = float3((e & 1u) ? 1.0 : -1.0, s, (e & 2u) ? 1.0 : -1.0); }
                else { uint e = edge - 8; p = float3((e & 1u) ? 1.0 : -1.0, (e & 2u) ? 1.0 : -1.0, s); }
                return p * 0.34 + float3(0.0, 0.22, 0.0);
            } else {
                // Enclosing pyramid
                float level = pow(h1, 0.55);
                int edge = int(id % 4);
                float sidePos = h2 * 2.0 - 1.0;
                float r = level * 1.02;
                float px = 0.0, pz = 0.0;
                if (edge == 0) { px = sidePos * r; pz = -r; }
                else if (edge == 1) { px = r; pz = sidePos * r; }
                else if (edge == 2) { px = sidePos * r; pz = r; }
                else { px = -r; pz = sidePos * r; }
                return float3(px, level * 1.5 - 0.72, pz);
            }
        }
        default: { // Platonic Nest (Tetrahedron -> Cube -> Octahedron -> Sphere!)
            uint layerPick = id % 4;
            if (layerPick == 0) {
                // Inner Tetrahedron
                int face = int(id % 4);
                float s1 = 1.0 - sqrt(h1), s2 = sqrt(h1) * (1.0 - h2), s3 = sqrt(h1) * h2;
                float3 v[4] = { float3(1,1,1), float3(-1,-1,1), float3(-1,1,-1), float3(1,-1,-1) };
                return (v[face] * s1 + v[(face + 1) % 4] * s2 + v[(face + 2) % 4] * s3) * 0.32;
            } else if (layerPick == 1) {
                // Second layer: Wireframe Cube
                uint edge = id % 12;
                float s = h1 * 2.0 - 1.0;
                float3 p = float3(0.0);
                if (edge < 4) p = float3(s, (edge & 1u) ? 1.0 : -1.0, (edge & 2u) ? 1.0 : -1.0);
                else if (edge < 8) { uint e = edge - 4; p = float3((e & 1u) ? 1.0 : -1.0, s, (e & 2u) ? 1.0 : -1.0); }
                else { uint e = edge - 8; p = float3((e & 1u) ? 1.0 : -1.0, (e & 2u) ? 1.0 : -1.0, s); }
                return p * 0.56;
            } else if (layerPick == 2) {
                // Third layer: Octahedron
                float sx = (id % 2 == 0) ? 1.0 : -1.0;
                float sy = ((id / 2) % 2 == 0) ? 1.0 : -1.0;
                float sz = ((id / 4) % 2 == 0) ? 1.0 : -1.0;
                float s = max(0.001, h1 + h2 + h3);
                return float3((h1 / s) * sx, (h2 / s) * sy, (h3 / s) * sz) * 0.88;
            } else {
                // Outer Celestial Sphere
                float y = 1.0 - 2.0 * h1;
                float r = sqrt(max(0.0, 1.0 - y * y));
                float th = h2 * 2.0 * PI;
                return float3(cos(th) * r, y, sin(th) * r) * 1.16;
            }
        }
    }
}

kernel void updateParticles(
    device Particle* particles [[buffer(0)]],
    constant Uniforms& uni [[buffer(1)]],
    uint id [[thread_position_in_grid]]
) {
    if (id >= uni.particleCount) return;

    Particle p = particles[id];
    float u = float(id) / float(uni.particleCount);

    float3 targetA = sampleSacredForm(uni.formA, id, uni.particleCount, u, uni.time, uni.evolution);
    float3 targetB = (uni.morphBlend > 0.0001)
        ? sampleSacredForm(uni.formB, id, uni.particleCount, u, uni.time, uni.evolution)
        : targetA;
    float3 target = mix(targetA, targetB, uni.morphBlend);

    // Critically-damped smooth spring toward sacred geometry target (zero jumps ever!)
    float k = min(1.0, uni.dt * 6.5);
    p.pos.xyz += (target - p.pos.xyz) * k;

    // Project current position to compute screen-space finger swish interaction
    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.40;
    float2 center = float2(w * 0.5, h * 0.43);

    float breathRadius = 0.48 + uni.fill * 0.94;
    float rotY = uni.time * (0.14 + sin(uni.sessionSeed) * 0.03) + uni.sessionSeed;
    float rotX = 0.30 + sin(uni.time * 0.16 + uni.sessionSeed) * 0.22;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = (layer < 1.5) ? 1.0 : ((layer < 2.5) ? 1.15 : (1.36 + uni.fill * 0.18));
    float3 v = p.pos.xyz * layerScale * breathRadius;
    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;
    float persp = 1.0 / max(0.38, 2.38 - z2 * 0.50);
    float2 screenPos = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    // Interactive finger swish & hold vortex
    float swishSpring = (uni.isTouching != 0) ? 0.30 : 1.35;
    float damping = exp(((uni.isTouching != 0) ? -2.2 : -3.2) * uni.dt);

    if (uni.isTouching != 0) {
        float2 diff = screenPos - uni.touchPos;
        float distSq = dot(diff, diff);
        float rad = 148.0;
        if (distSq < rad * rad) {
            float dist = max(8.0, sqrt(distSq));
            float falloff = 1.0 - (dist / rad);
            float push = falloff * falloff * 1800.0 * uni.dt;
            float2 dir = diff / dist;
            // Radial push + fluid tangential swirl + finger drag velocity!
            float2 tangent = float2(-dir.y, dir.x);
            p.offsetVel.xy += dir * push + tangent * (push * 0.35) + uni.touchVel * (falloff * 0.42);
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
    float baseScale = min(w, h) * 0.40;
    float2 center = float2(w * 0.5, h * 0.43);

    float breathRadius = 0.48 + uni.fill * 0.94;
    float rotY = uni.time * (0.14 + sin(uni.sessionSeed) * 0.03) + uni.sessionSeed;
    float rotX = 0.30 + sin(uni.time * 0.16 + uni.sessionSeed) * 0.22;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = (layer < 1.5) ? 1.0 : ((layer < 2.5) ? 1.15 : (1.36 + uni.fill * 0.18));
    float3 v = p.pos.xyz * layerScale * breathRadius;

    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;

    float persp = 1.0 / max(0.38, 2.38 - z2 * 0.50);
    float2 screenPt = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    // Convert pixel coordinates -> Metal NDC [-1..1]
    float2 ndc = float2(
        (screenPt.x / w) * 2.0 - 1.0,
        1.0 - (screenPt.y / h) * 2.0
    );

    float depth = clamp((z2 + 1.4) / 2.8, 0.0, 1.0);
    float3 col = paletteColor(uni.huePhase + p.pos.w * 0.16 + uni.fill * 0.06);
    if (id % 11 == 0) {
        col = mix(col, float3(1.0), 0.72);
    }

    float ptSize = (layer < 1.5)
        ? (3.8 + depth * 5.8) * (0.85 + uni.fill * 0.40)
        : ((layer < 2.5) ? (2.8 + depth * 4.2) : (7.5 + depth * 12.0));

    float alpha = (layer < 1.5)
        ? (0.14 + depth * 0.24) * (0.72 + uni.fill * 0.28)
        : ((layer < 2.5) ? (0.08 + depth * 0.14) : (0.025 + depth * 0.045));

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

    // True additive glowing bokeh stardust kernel!
    float glow = exp(-r2 * 4.6);
    float core = exp(-r2 * 16.0) * 0.55;
    float intensity = glow + core;
    return float4(in.color.rgb * intensity, in.color.a * glow);
}
