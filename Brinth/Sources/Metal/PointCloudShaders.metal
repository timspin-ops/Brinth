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
constant float GOLDEN_ANGLE = 2.39996322973;
constant float PHI = 1.61803398875;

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

    float3 c0 = float3(0.45, 0.96, 0.90); // sea-glass cyan
    float3 c1 = float3(0.58, 0.80, 1.00); // glacier sky
    float3 c2 = float3(0.78, 0.68, 1.00); // opal lavender
    float3 c3 = float3(1.00, 0.70, 0.82); // twilight rose
    float3 c4 = float3(1.00, 0.88, 0.58); // champagne gold
    float3 c5 = float3(0.48, 0.95, 0.76); // aurora emerald

    float3 a = c0, b = c1;
    if (idx == 0) { a = c0; b = c1; }
    else if (idx == 1) { a = c1; b = c2; }
    else if (idx == 2) { a = c2; b = c3; }
    else if (idx == 3) { a = c3; b = c4; }
    else if (idx == 4) { a = c4; b = c5; }
    else { a = c5; b = c0; }

    return mix(a, b, t);
}

// MARK: - Exact Inscribed Geometric Primitives (Every solid mathematically seated inside the unit sphere!)

static float3 sampleSphere(float r, float h1, float h2) {
    float y = 1.0 - 2.0 * h1;
    float rad = sqrt(max(0.0, 1.0 - y * y));
    float th = h2 * 2.0 * PI;
    return float3(cos(th) * rad, y, sin(th) * rad) * r;
}

static float3 sampleTetrahedron(float r, bool dual, float h1, float h3) {
    float s = dual ? -1.0 : 1.0;
    float3 v[4] = {
        normalize(float3( 1,  s,  1)) * r,
        normalize(float3(-1, -s,  1)) * r,
        normalize(float3(-1,  s, -1)) * r,
        normalize(float3( 1, -s, -1)) * r
    };
    uint e = uint(h3 * 6.0) % 6u;
    uint a = (e < 3u) ? 0u : ((e < 5u) ? 1u : 2u);
    uint b = (e == 0u) ? 1u : ((e == 1u) ? 2u : ((e == 2u) ? 3u : ((e == 3u) ? 2u : 3u)));
    return mix(v[a], v[b], h1);
}

static float3 sampleCube(float r, float h1, float h3) {
    // 8 vertices at (+/-1, +/-1, +/-1) / sqrt(3) * r -> EXACTLY inscribed on sphere radius r!
    float halfSide = r / sqrt(3.0);
    uint edge = uint(h3 * 12.0) % 12u;
    float s = h1 * 2.0 - 1.0;
    float3 p;
    if (edge < 4u) {
        p = float3(s, (edge & 1u) ? 1.0 : -1.0, (edge & 2u) ? 1.0 : -1.0);
    } else if (edge < 8u) {
        uint e = edge - 4u;
        p = float3((e & 1u) ? 1.0 : -1.0, s, (e & 2u) ? 1.0 : -1.0);
    } else {
        uint e = edge - 8u;
        p = float3((e & 1u) ? 1.0 : -1.0, (e & 2u) ? 1.0 : -1.0, s);
    }
    return p * halfSide;
}

static float3 sampleOctahedron(float r, float h1, float h3) {
    // Exact dual of the Cube: 6 vertices at +/-X, +/-Y, +/-Z axes (face centers of the Cube!)
    float3 v[6] = {
        float3( r, 0, 0), float3(-r, 0, 0),
        float3( 0, r, 0), float3( 0,-r, 0),
        float3( 0, 0, r), float3( 0, 0,-r)
    };
    uint e = uint(h3 * 12.0) % 12u;
    uint a, b;
    if (e == 0u)      { a = 2; b = 0; }
    else if (e == 1u) { a = 2; b = 1; }
    else if (e == 2u) { a = 2; b = 4; }
    else if (e == 3u) { a = 2; b = 5; }
    else if (e == 4u) { a = 3; b = 0; }
    else if (e == 5u) { a = 3; b = 1; }
    else if (e == 6u) { a = 3; b = 4; }
    else if (e == 7u) { a = 3; b = 5; }
    else if (e == 8u) { a = 0; b = 4; }
    else if (e == 9u) { a = 4; b = 1; }
    else if (e == 10u){ a = 1; b = 5; }
    else              { a = 5; b = 0; }
    return mix(v[a], v[b], h1);
}

static float3 sampleIcosahedron(float r, float h1, float h3) {
    // Exact 12 vertices of regular Icosahedron from 3 orthogonal golden rectangles
    float3 v[12] = {
        normalize(float3( 0,  1,  PHI)) * r, normalize(float3( 0, -1,  PHI)) * r,
        normalize(float3( 0,  1, -PHI)) * r, normalize(float3( 0, -1, -PHI)) * r,
        normalize(float3( 1,  PHI,  0)) * r, normalize(float3(-1,  PHI,  0)) * r,
        normalize(float3( 1, -PHI,  0)) * r, normalize(float3(-1, -PHI,  0)) * r,
        normalize(float3( PHI,  0,  1)) * r, normalize(float3(-PHI,  0,  1)) * r,
        normalize(float3( PHI,  0, -1)) * r, normalize(float3(-PHI,  0, -1)) * r
    };
    const uint2 edges[30] = {
        {0,1},{0,4},{0,5},{0,8},{0,9},
        {1,6},{1,7},{1,8},{1,9},
        {2,3},{2,4},{2,5},{2,10},{2,11},
        {3,6},{3,7},{3,10},{3,11},
        {4,5},{4,8},{4,10},
        {5,9},{5,11},
        {6,7},{6,8},{6,10},
        {7,9},{7,11},
        {8,10},{9,11}
    };
    uint idx = uint(h3 * 30.0) % 30u;
    uint2 e = edges[idx];
    return mix(v[e.x], v[e.y], h1);
}

static float3 sampleDodecahedron(float r, float h1, float h3) {
    // Exact 20 vertices of regular Dodecahedron: 8 cube corners + 12 golden rectangle points
    float ip = 1.0 / PHI;
    float3 v[20] = {
        normalize(float3( 1,  1,  1)) * r, normalize(float3( 1,  1, -1)) * r,
        normalize(float3( 1, -1,  1)) * r, normalize(float3( 1, -1, -1)) * r,
        normalize(float3(-1,  1,  1)) * r, normalize(float3(-1,  1, -1)) * r,
        normalize(float3(-1, -1,  1)) * r, normalize(float3(-1, -1, -1)) * r,
        normalize(float3( 0,  ip,  PHI)) * r, normalize(float3( 0, -ip,  PHI)) * r,
        normalize(float3( 0,  ip, -PHI)) * r, normalize(float3( 0, -ip, -PHI)) * r,
        normalize(float3( ip,  PHI,  0)) * r, normalize(float3(-ip,  PHI,  0)) * r,
        normalize(float3( ip, -PHI,  0)) * r, normalize(float3(-ip, -PHI,  0)) * r,
        normalize(float3( PHI,  0,  ip)) * r, normalize(float3( PHI,  0, -ip)) * r,
        normalize(float3(-PHI,  0,  ip)) * r, normalize(float3(-PHI,  0, -ip)) * r
    };
    const uint2 edges[30] = {
        {8,9},{10,11},{12,13},{14,15},{16,17},{18,19},
        {0,8},{0,12},{0,16},{1,10},{1,12},{1,17},
        {2,9},{2,14},{2,16},{3,11},{3,14},{3,17},
        {4,8},{4,13},{4,18},{5,10},{5,13},{5,19},
        {6,9},{6,15},{6,18},{7,11},{7,15},{7,19}
    };
    uint idx = uint(h3 * 30.0) % 30u;
    uint2 e = edges[idx];
    return mix(v[e.x], v[e.y], h1);
}

// MARK: - Continuous Sacred Genesis Progression (Each stage builds directly upon the previous!)
static float3 sampleGenesisStage(uint stage, uint id, float h1, float h2, float h3, float h4) {
    // True geometric nesting radii:
    //   Outer Sphere:       R = 1.04
    //   Dodecahedron:       R = 0.96
    //   Icosahedron:        R = 0.86
    //   Cube:               R = 0.84 (edge = 0.97) -> inscribed inside sphere!
    //   Star Tetrahedron:   R = 0.84 (shares the EXACT 8 vertices of the Cube!)
    //   Octahedron:         R = 0.485 (exact face centers of the Cube = R_cube / sqrt(3)!)
    switch (stage) {
        case 0: // Stage 1: The Monad — Pure breathing luminous sphere
            return sampleSphere(1.02, h1, h2);

        case 1: { // Stage 2: Vesica Piscis — Compass bisects the sphere into twin interlocked orbs
            float side = (h4 < 0.5) ? -0.44 : 0.44;
            return sampleSphere(0.76, h1, h2) + float3(side, 0.0, 0.0);
        }

        case 2: // Stage 3: Outer Sphere + First Tetrahedron (Fire) emerging within
            if (h4 < 0.52) return sampleSphere(1.04, h1, h2);
            return sampleTetrahedron(1.04, false, h1, h3);

        case 3: // Stage 4: Star Tetrahedron (Merkaba) — Dual tetrahedron blooms inside the sphere
            if (h4 < 0.36) return sampleSphere(1.04, h1, h2);
            if (h4 < 0.68) return sampleTetrahedron(1.04, false, h1, h3);
            return sampleTetrahedron(1.04, true, h1, h3);

        case 4: // Stage 5: Cube (Earth) materializes directly around the 8 vertices of the Star Tetrahedron!
            if (h4 < 0.28) return sampleSphere(1.04, h1, h2);
            if (h4 < 0.50) return sampleTetrahedron(1.04, false, h1, h3);
            if (h4 < 0.72) return sampleTetrahedron(1.04, true, h1, h3);
            return sampleCube(1.04, h1, h3);

        case 5: // Stage 6: Octahedron (Air) — Exact dual seated at the 6 face-centers of the Cube!
            if (h4 < 0.26) return sampleSphere(1.04, h1, h2);
            if (h4 < 0.58) return sampleCube(1.04, h1, h3);
            return sampleOctahedron(1.04 / sqrt(3.0), h1, h3);

        case 6: // Stage 7: Icosahedron (Water) — Golden-ratio sphere joins the nesting!
            if (h4 < 0.22) return sampleSphere(1.04, h1, h2);
            if (h4 < 0.48) return sampleCube(0.82, h1, h3);
            if (h4 < 0.68) return sampleOctahedron(0.82 / sqrt(3.0), h1, h3);
            return sampleIcosahedron(1.04, h1, h3);

        case 7: // Stage 8: Dodecahedron (Aether) — Dual of the Icosahedron wraps the geometry!
            if (h4 < 0.20) return sampleSphere(1.06, h1, h2);
            if (h4 < 0.48) return sampleIcosahedron(0.92, h1, h3);
            return sampleDodecahedron(1.06, h1, h3);

        default: // Stage 9: Complete Nested Platonic Universe — ALL 5 solids inside the celestial sphere!
            if (h4 < 0.16) return sampleSphere(1.08, h1, h2);
            if (h4 < 0.34) return sampleDodecahedron(1.00, h1, h3);
            if (h4 < 0.52) return sampleIcosahedron(0.86, h1, h3);
            if (h4 < 0.70) return sampleCube(0.76, h1, h3);
            if (h4 < 0.84) return sampleTetrahedron(0.76, false, h1, h3);
            return sampleOctahedron(0.76 / sqrt(3.0), h1, h3);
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

    float3 targetA = sampleGenesisStage(uni.formA % 9u, id, h1, h2, h3, h4);
    float3 targetB = (uni.morphBlend > 0.0001)
        ? sampleGenesisStage(uni.formB % 9u, id, h1, h2, h3, h4)
        : targetA;
    float3 sacredTarget = mix(targetA, targetB, uni.morphBlend);
    float3 target = (uni.digitMorph > 0.0001)
        ? mix(sacredTarget, digitTargets[id].xyz, uni.digitMorph)
        : sacredTarget;

    // Critically-damped smooth spring glide — ZERO jumps, ZERO glitches!
    float k = min(1.0, uni.dt * 4.8);
    p.pos.xyz += (target - p.pos.xyz) * k;

    // Project to screen space for silky finger-hold vortex
    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.40;
    float2 center = float2(w * 0.5, h * 0.43);

    // Flatten rotation smoothly when forming digits so the time is crystal-clear facing you!
    float rotWeight = 1.0 - uni.digitMorph;
    float breathRadius = mix(0.52 + uni.fill * 0.86, 1.02, uni.digitMorph);
    float rotY = (uni.time * 0.14 + uni.sessionSeed) * rotWeight;
    float rotX = (0.28 + sin(uni.time * 0.12 + uni.sessionSeed) * 0.22) * rotWeight;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.14, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;
    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;
    float persp = 1.0 / max(0.40, 2.40 - z2 * 0.48);
    float2 screenPos = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    // Hold finger = serene parted vortex pocket; lift = slow dreamy drift back!
    float swishSpring = (uni.isTouching != 0) ? 0.30 : 1.25;
    float damping = exp(((uni.isTouching != 0) ? -2.2 : -3.2) * uni.dt);

    if (uni.isTouching != 0) {
        float2 diff = screenPos - uni.touchPos;
        float distSq = dot(diff, diff);
        float rad = 148.0;
        if (distSq < rad * rad) {
            float dist = max(8.0, sqrt(distSq));
            float falloff = 1.0 - (dist / rad);
            float push = falloff * falloff * 1650.0 * uni.dt;
            float2 dir = diff / dist;
            float2 tangent = float2(-dir.y, dir.x);
            p.offsetVel.xy += dir * push + tangent * (push * 0.35) + uni.touchVel * (falloff * 0.40);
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

    // Flatten rotation smoothly when forming digits so the time is crystal-clear facing you!
    float rotWeight = 1.0 - uni.digitMorph;
    float breathRadius = mix(0.52 + uni.fill * 0.86, 1.02, uni.digitMorph);
    float rotY = (uni.time * 0.14 + uni.sessionSeed) * rotWeight;
    float rotX = (0.28 + sin(uni.time * 0.12 + uni.sessionSeed) * 0.22) * rotWeight;
    float cosY = cos(rotY), sinY = sin(rotY);
    float cosX = cos(rotX), sinX = sin(rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.14, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;

    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;

    float persp = 1.0 / max(0.40, 2.40 - z2 * 0.48);
    float2 screenPt = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    float2 ndc = float2(
        (screenPt.x / w) * 2.0 - 1.0,
        1.0 - (screenPt.y / h) * 2.0
    );

    float depth = clamp((z2 + 1.3) / 2.6, 0.0, 1.0);
    // Subtle radial color harmony: inner solids glow warmer than outer celestial shell!
    float radialHue = length(p.pos.xyz) * 0.18;
    float3 col = paletteColor(uni.huePhase + radialHue + uni.fill * 0.05);
    if (id % 13 == 0) {
        col = mix(col, float3(1.0), 0.72);
    }

    float ptSize = (layer < 2.5)
        ? (3.4 + depth * 5.2) * (0.85 + uni.fill * 0.36)
        : (6.5 + depth * 9.5);

    float alpha = (layer < 2.5)
        ? (0.15 + depth * 0.24) * (0.72 + uni.fill * 0.28)
        : (0.025 + depth * 0.045);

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

    float glow = exp(-r2 * 4.8);
    float core = exp(-r2 * 18.0) * 0.60;
    float intensity = glow + core;
    return float4(in.color.rgb * intensity, in.color.a * glow);
}
