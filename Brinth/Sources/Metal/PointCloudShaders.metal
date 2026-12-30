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
    float rotY;
    float rotX;
};

struct VertexOut {
    float4 position [[position]];
    float pointSize [[point_size]];
    float4 color;
};

constant float PI = 3.14159265359;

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

// Rich, velvety, non-neon serene palette (never burns out to flat white!)
static float3 paletteColor(float phase) {
    float norm = fract(phase);
    float scaled = norm * 6.0;
    int idx = int(floor(scaled)) % 6;
    float t = smoothStepVal(0.0, 1.0, fract(scaled));

    float3 c0 = float3(0.32, 0.84, 0.82); // misty sea-glass teal
    float3 c1 = float3(0.40, 0.64, 0.92); // twilight glacier blue
    float3 c2 = float3(0.64, 0.50, 0.88); // soft dusk lavender
    float3 c3 = float3(0.88, 0.56, 0.70); // muted petal rose
    float3 c4 = float3(0.92, 0.76, 0.48); // warm pearl amber
    float3 c5 = float3(0.38, 0.86, 0.68); // quiet aurora mint

    float3 a = c0, b = c1;
    if (idx == 0) { a = c0; b = c1; }
    else if (idx == 1) { a = c1; b = c2; }
    else if (idx == 2) { a = c2; b = c3; }
    else if (idx == 3) { a = c3; b = c4; }
    else if (idx == 4) { a = c4; b = c5; }
    else { a = c5; b = c0; }

    return mix(a, b, t);
}

// Smooth organic 3D curl-like flow field
static float3 flowField(float3 p, float t, float evo) {
    float f = 1.65 + 0.35 * sin(evo * 0.25);
    return float3(
        sin(p.y * f + t * 0.32 + evo) * cos(p.z * 1.4 - t * 0.21),
        sin(p.z * f + t * 0.27 - evo * 0.6) * cos(p.x * 1.3 + t * 0.24),
        sin(p.x * f - t * 0.23 + evo * 0.4) * cos(p.y * 1.5 + t * 0.26)
    );
}

// 8 pure abstract, amorphous, sometimes-symmetrical flowing wave/silk fields
// (NO literal objects — no DNA, no black hole, no solar system, no rigid knots!)
static float3 sampleAbstractFlow(uint mode, uint id, float h1, float h2, float h3, float h4, float t, float evo) {
    float modeIdx = float(mode % 8u);
    float angle = h1 * 2.0 * PI;
    float spread = pow(h2, 0.62);

    switch (mode % 8u) {
        case 0: { // Silk Aurora Ribbons — undulating luminous curtains drifting gently
            float u = (h1 - 0.5) * 2.2;
            float v = (h2 - 0.5) * 1.5;
            float band = (h4 < 0.5) ? -0.32 : 0.32;
            float wave = sin(u * 2.6 + t * 0.34 + evo) * 0.36 + cos(v * 2.0 - t * 0.24) * 0.22;
            float3 p = float3(u, v * 0.72 + wave * 0.45, band + wave + (h3 - 0.5) * 0.38);
            return p + flowField(p, t, evo) * 0.22;
        }

        case 1: { // Breathing Petal Mist — soft symmetrical 4–8 fold airy flower haze
            float petals = 4.0 + floor(fmod(abs(evo) + modeIdx, 5.0));
            float r = (0.28 + 0.78 * abs(cos(angle * petals * 0.5 + t * 0.12))) * (0.45 + 0.58 * spread);
            float z = sin(angle * petals + t * 0.28) * 0.26 + (h3 - 0.5) * 0.32;
            float3 p = float3(cos(angle) * r, sin(angle) * r, z);
            return p + flowField(p, t * 0.85, evo) * 0.18;
        }

        case 2: { // Concentric Wave Interference — soft pulsing harmonic ripples
            float r = spread * 1.24;
            float k = 5.5 + 2.0 * sin(evo * 0.3);
            float y = sin(r * k - t * 1.25) * 0.28 * (1.0 - r * 0.25) + (h3 - 0.5) * 0.18;
            float3 p = float3(cos(angle) * r, y, sin(angle) * r);
            return p + flowField(p, t * 0.7, evo) * 0.14;
        }

        case 3: { // Amorphous Billowing Veil — pure organic 3D mist cloud in slow motion
            float3 seedPos = float3((h1 - 0.5) * 2.1, (h2 - 0.5) * 1.6, (h3 - 0.5) * 1.8);
            float3 drift = flowField(seedPos, t * 0.8, evo) * 0.58;
            return (seedPos + drift) * 0.86;
        }

        case 4: { // Tidal Silk Swirls — dual sweeping misty currents crossing gently
            float dir = (h4 < 0.5) ? 1.0 : -1.0;
            float r = 0.28 + spread * 0.96;
            float th = angle + r * 2.8 * dir + t * 0.16 * dir;
            float y = (h3 - 0.5) * (0.34 + 0.22 * sin(r * 4.0 + t * 0.3));
            float3 p = float3(cos(th) * r, y + sin(th * 2.0) * 0.18, sin(th) * r);
            return p + flowField(p, t, evo) * 0.16;
        }

        case 5: { // Symmetrical Horizon Lotus — airy layered ripples opening like mist over water
            float ring = floor(h4 * 3.0) / 3.0;
            float lobes = 6.0;
            float r = (0.36 + ring * 0.74) * (0.76 + 0.24 * cos(angle * lobes + t * 0.22));
            float y = (ring - 0.3) * 0.42 + sin(r * 5.0 - t * 0.9) * 0.14 + (h3 - 0.5) * 0.16;
            return float3(cos(angle) * r, y, sin(angle) * r) + flowField(float3(r, y, angle), t * 0.5, evo) * 0.12;
        }

        case 6: { // Pulsing Wind Currents — sweeping horizontal ribbons of soft light
            float y = (h2 - 0.5) * 1.45;
            float x = (h1 - 0.5) * 2.2;
            float z = sin(x * 2.4 + t * 0.38 + y * 1.6) * 0.42 + (h3 - 0.5) * 0.44;
            float waveY = y + cos(x * 1.8 - t * 0.28 + evo) * 0.22;
            return float3(x, waveY, z) + flowField(float3(x, y, z), t * 0.65, evo) * 0.18;
        }

        default: { // Drifting Luminous Shell — wide breathable airy nebula halo
            float y = 1.0 - 2.0 * h1;
            float rad = sqrt(max(0.0, 1.0 - y * y));
            float th = h2 * 2.0 * PI + t * 0.08;
            float shell = 0.62 + 0.56 * h3;
            float3 p = float3(cos(th) * rad, y * 0.86, sin(th) * rad) * shell;
            return p + flowField(p, t * 0.75, evo) * 0.24;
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

    float3 targetA = sampleAbstractFlow(uni.formA % 8u, id, h1, h2, h3, h4, uni.time, uni.evolution);
    float3 targetB = (uni.morphBlend > 0.0001)
        ? sampleAbstractFlow(uni.formB % 8u, id, h1, h2, h3, h4, uni.time, uni.evolution)
        : targetA;
    float3 organicTarget = mix(targetA, targetB, uni.morphBlend);
    float3 target = (uni.digitMorph > 0.0001)
        ? mix(organicTarget, digitTargets[id].xyz, uni.digitMorph)
        : organicTarget;

    // Gentle silky fluid glide
    float k = min(1.0, uni.dt * 2.2);
    p.pos.xyz += (target - p.pos.xyz) * k;

    // Screen-space projection for dreamy finger-hold vortex
    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.42;
    float2 center = float2(w * 0.5, h * 0.40);

    // Always keep the sculpture close-up & intimate so no transition is lost in the distance!
    // Breath drives wave amplitude, curl bloom, color warmth & glow intensity.
    float breathRadius = mix(0.94 + uni.fill * 0.18, 0.96, uni.digitMorph);
    float cosY = cos(uni.rotY), sinY = sin(uni.rotY);
    float cosX = cos(uni.rotX), sinX = sin(uni.rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.16, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;
    // Direct close-up flow/wave swell driven by breath!
    v += flowField(p.pos.xyz * 1.4, uni.time * 0.75, uni.evolution) * (0.04 + 0.18 * uni.fill) * (1.0 - uni.digitMorph);
    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;
    float persp = 1.0 / max(0.42, 2.25 - z2 * 0.44);
    float2 screenPos = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    float swishSpring = (uni.isTouching != 0) ? 0.24 : 1.05;
    float damping = exp(((uni.isTouching != 0) ? -2.0 : -3.0) * uni.dt);

    if (uni.isTouching != 0) {
        float2 diff = screenPos - uni.touchPos;
        float distSq = dot(diff, diff);
        float rad = 160.0;
        if (distSq < rad * rad) {
            float dist = max(8.0, sqrt(distSq));
            float falloff = 1.0 - (dist / rad);
            float push = falloff * falloff * 1700.0 * uni.dt;
            float2 dir = diff / dist;
            float2 tangent = float2(-dir.y, dir.x);
            p.offsetVel.xy += dir * push + tangent * (push * 0.48) + uni.touchVel * (falloff * 0.42);
        }
    }

    p.offsetVel.xy += -p.offset.xy * swishSpring * uni.dt;
    p.offsetVel.xy *= damping;
    p.offset.xy += p.offsetVel.xy * uni.dt;

    particles[id] = p;
}

// Primary luminous abstract field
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
    float2 center = float2(w * 0.5, h * 0.40);

    float breathRadius = mix(0.94 + uni.fill * 0.18, 0.96, uni.digitMorph);
    float cosY = cos(uni.rotY), sinY = sin(uni.rotY);
    float cosX = cos(uni.rotX), sinX = sin(uni.rotX);

    float layer = p.offset.z;
    float layerScale = mix((layer < 2.5) ? 1.0 : 1.16, 1.0, uni.digitMorph);
    float3 v = p.pos.xyz * layerScale * breathRadius;
    v += flowField(p.pos.xyz * 1.4, uni.time * 0.75, uni.evolution) * (0.04 + 0.18 * uni.fill) * (1.0 - uni.digitMorph);

    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;

    float persp = 1.0 / max(0.42, 2.08 - z2 * 0.44);
    float2 screenPt = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    float2 ndc = float2(
        (screenPt.x / w) * 2.0 - 1.0,
        1.0 - (screenPt.y / h) * 2.0
    );

    float depth = clamp((z2 + 1.3) / 2.6, 0.0, 1.0);
    float radial = clamp(length(p.pos.xyz) * 0.46, 0.0, 1.0);
    float3 col = paletteColor(uni.huePhase + radial * 0.30 + p.pos.w * 0.12 + uni.fill * 0.08);
    if (id % 10 == 0) {
        col = mix(col, float3(1.0), 0.55);
    }

    // Goldilocks brightness: vividly visible without blowing out to solid white!
    float breathBrightness = 0.62 + 0.58 * uni.fill;

    float ptSize = (layer < 2.5)
        ? (4.4 + depth * 6.8) * (0.90 + uni.fill * 0.32)
        : (10.5 + depth * 15.0);

    float alpha = (layer < 2.5)
        ? (0.14 + depth * 0.22) * breathBrightness
        : (0.032 + depth * 0.048) * breathBrightness;

    out.position = float4(ndc, 0.0, 1.0);
    out.pointSize = ptSize;
    out.color = float4(col, alpha);
    return out;
}

// Subtle shimmering reflection pass cast across the dark water / landscape beneath!
vertex VertexOut vertexReflection(
    device const Particle* particles [[buffer(0)]],
    constant Uniforms& uni [[buffer(1)]],
    uint id [[vertex_id]]
) {
    VertexOut out;
    // Use 1/4 of particles for a soft gossamer reflection
    if (id % 4u != 0u || uni.digitMorph > 0.4) {
        out.position = float4(2.0, 2.0, 0.0, 1.0);
        out.pointSize = 0.0;
        out.color = float4(0.0);
        return out;
    }

    Particle p = particles[id];
    float w = uni.resolution.x;
    float h = uni.resolution.y;
    float baseScale = min(w, h) * 0.42;
    float2 center = float2(w * 0.5, h * 0.40);

    float breathRadius = 0.76 + uni.fill * 0.48;
    float cosY = cos(uni.rotY), sinY = sin(uni.rotY);
    float cosX = cos(uni.rotX), sinX = sin(uni.rotX);

    float3 v = p.pos.xyz * breathRadius;
    float x1 = v.x * cosY + v.z * sinY;
    float z1 = -v.x * sinY + v.z * cosY;
    float y2 = v.y * cosX - z1 * sinX;
    float z2 = v.y * sinX + z1 * cosX;

    float persp = 1.0 / max(0.42, 2.25 - z2 * 0.44);
    float2 screenPt = center + float2(x1, y2) * baseScale * 1.92 * persp + p.offset.xy;

    // Mirror softly below the horizon line (h * 0.60) with water-ripple shimmer!
    float horizonY = h * 0.62;
    float mirroredY = horizonY + (horizonY - screenPt.y) * 0.42 + 22.0;
    float rippleX = sin(mirroredY * 0.14 - uni.time * 1.6 + p.pos.w * 6.0) * (6.0 + (mirroredY - horizonY) * 0.05);

    float2 refPt = float2(screenPt.x + rippleX, mirroredY);
    float2 ndc = float2(
        (refPt.x / w) * 2.0 - 1.0,
        1.0 - (refPt.y / h) * 2.0
    );

    float fadeBelow = clamp(1.0 - (mirroredY - horizonY) / (h * 0.40), 0.0, 1.0);
    float radial = clamp(length(p.pos.xyz) * 0.46, 0.0, 1.0);
    float3 col = paletteColor(uni.huePhase + radial * 0.30 + p.pos.w * 0.10);

    out.position = float4(ndc, 0.0, 1.0);
    out.pointSize = 12.0 + (1.0 - fadeBelow) * 14.0;
    out.color = float4(col, 0.085 * fadeBelow * (1.0 - uni.digitMorph));
    return out;
}

fragment float4 fragmentParticles(
    VertexOut in [[stage_in]],
    float2 pointCoord [[point_coord]]
) {
    float2 uv = pointCoord * 2.0 - 1.0;
    float r2 = dot(uv, uv);
    if (r2 > 1.0) discard_fragment();

    // Silky Gaussian bokeh (no harsh blown-out white center!)
    float glow = exp(-r2 * 4.2);
    return float4(in.color.rgb * glow, in.color.a * glow);
}
