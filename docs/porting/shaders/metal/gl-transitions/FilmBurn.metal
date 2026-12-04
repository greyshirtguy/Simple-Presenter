#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of the GLSL degrees() function
template<typename T>
inline T degrees(T r)
{
    return r * T(57.2957795131);
}

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

static inline __attribute__((always_inline))
float rand(thread const float& co)
{
    return fract(sin((co * 24.98979949951171875) + 2.309999942779541015625) * 43758.546875);
}

static inline __attribute__((always_inline))
float apow(thread const float& a, thread const float& b)
{
    return powr(abs(a), b) * sign(b);
}

static inline __attribute__((always_inline))
float3 pow3(thread const float3& a, thread const float3& b)
{
    float param = a.x;
    float param_1 = b.x;
    float param_2 = a.y;
    float param_3 = b.y;
    float param_4 = a.z;
    float param_5 = b.z;
    return float3(apow(param, param_1), apow(param_2, param_3), apow(param_4, param_5));
}

static inline __attribute__((always_inline))
float sigmoid(thread const float& x, thread const float& a)
{
    float b = powr(x * 2.0, a) / 2.0;
    if (x > 0.5)
    {
        b = 1.0 - (powr(2.0 - (x * 2.0), a) / 2.0);
    }
    return b;
}

static inline __attribute__((always_inline))
float smooth_mix(thread const float& a, thread const float& b, thread const float& c)
{
    float param = c;
    float param_1 = 2.0;
    return mix(a, b, sigmoid(param, param_1));
}

static inline __attribute__((always_inline))
float random(thread float2& co, thread const float& shft)
{
    co += float2(10.0);
    float param = fract(sin(dot(co, float2(12.98980045318603515625 + (floor(shft) * 0.5), 80.542999267578125))) * 43758.546875);
    float param_1 = fract(sin(dot(co, float2(12.98980045318603515625 + (floor(shft + 1.0) * 0.5), 80.542999267578125))) * 43758.546875);
    float param_2 = fract(shft);
    return smooth_mix(param, param_1, param_2);
}

static inline __attribute__((always_inline))
float smooth_random(thread const float2& co, thread const float& shft)
{
    float2 param = floor(co);
    float param_1 = shft;
    float _218 = random(param, param_1);
    float2 param_2 = floor(co + float2(1.0, 0.0));
    float param_3 = shft;
    float _227 = random(param_2, param_3);
    float param_4 = _218;
    float param_5 = _227;
    float param_6 = fract(co.x);
    float2 param_7 = floor(co + float2(0.0, 1.0));
    float param_8 = shft;
    float _242 = random(param_7, param_8);
    float2 param_9 = floor(co + float2(1.0));
    float param_10 = shft;
    float _250 = random(param_9, param_10);
    float param_11 = _242;
    float param_12 = _250;
    float param_13 = fract(co.x);
    float param_14 = smooth_mix(param_4, param_5, param_6);
    float param_15 = smooth_mix(param_11, param_12, param_13);
    float param_16 = fract(co.y);
    return smooth_mix(param_14, param_15, param_16);
}

static inline __attribute__((always_inline))
float rand(thread const float2& co)
{
    return fract(sin(dot(co, float2(12.98980045318603515625, 78.233001708984375))) * 43758.546875);
}

static inline __attribute__((always_inline))
float4 getFromColor(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr)
{
    return fromTex.sample(fromTexSmplr, float2(uv.x, 1.0 - uv.y));
}

static inline __attribute__((always_inline))
float4 getToColor(thread const float2& uv, texture2d<float> toTex, sampler toTexSmplr)
{
    return toTex.sample(toTexSmplr, float2(uv.x, 1.0 - uv.y));
}

static inline __attribute__((always_inline))
float4 blended(thread const float2& p, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _276)
{
    float2 param = p;
    float2 param_1 = p;
    float param_2 = _276.progress;
    float param_3 = 10.0;
    return mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(sigmoid(param_2, param_3)));
}

static inline __attribute__((always_inline))
float4 transition(thread float2& p, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _276)
{
    float3 f = float3(0.0);
    for (float i = 0.0; i < 13.0; i += 1.0)
    {
        float param = i;
        float param_1 = i + 1.42999994754791259765625;
        float param_2 = i + 4.400000095367431640625;
        float param_3 = i + 2.400000095367431640625;
        f += float3(sin((((p.x * rand(param)) * 6.0) + (_276.progress * 8.0)) + rand(param_1)) * sin((((p.y * rand(param_2)) * 6.0) + (_276.progress * 6.0)) + rand(param_3)));
    }
    f += float3(4.0);
    f /= float3(11.0);
    float3 param_4 = f * float3(1.0, 0.699999988079071044921875, 0.60000002384185791015625);
    float3 param_5 = float3(1.0, 2.0 - sin(_276.progress * 3.1415927410125732421875), 1.2999999523162841796875);
    f = pow3(param_4, param_5);
    f *= sin(_276.progress * 3.1415927410125732421875);
    p -= float2(0.5);
    float2 param_6 = float2(_276.progress * 5.0);
    float param_7 = 6.30000019073486328125;
    p *= (1.0 + ((smooth_random(param_6, param_7) * sin(_276.progress * 3.1415927410125732421875)) * 0.0500000007450580596923828125));
    p += float2(0.5);
    float4 blurred_image = float4(0.0);
    float bluramount = sin(_276.progress * 3.1415927410125732421875) * 0.02999999932944774627685546875;
    for (float i_1 = 0.0; i_1 < 8.0; i_1 += 1.0)
    {
        float2 param_8 = float2(i_1, p.x + p.y);
        float2 q = float2(cos(degrees((i_1 / 8.0) * 360.0)), sin(degrees((i_1 / 8.0) * 360.0))) * (rand(param_8) + bluramount);
        float2 uv2 = p + (q * bluramount);
        float2 param_9 = uv2;
        blurred_image += blended(param_9, fromTex, fromTexSmplr, toTex, toTexSmplr, _276);
    }
    blurred_image /= float4(8.0);
    return blurred_image + float4(f, 0.0);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _276 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    float4 _481 = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _276);
    out.fragColor = _481 * _276.qt_Opacity;
    return out;
}

