#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float ratio;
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
float Linear_ease(thread const float& begin, thread const float& change, thread const float& duration, thread const float& time)
{
    return ((change * time) / duration) + begin;
}

static inline __attribute__((always_inline))
float Exponential_easeInOut(thread const float& begin, thread const float& change, thread const float& duration, thread float& time)
{
    if (time == 0.0)
    {
        return begin;
    }
    else
    {
        if (time == duration)
        {
            return begin + change;
        }
    }
    time /= (duration / 2.0);
    if (time < 1.0)
    {
        return ((change / 2.0) * powr(2.0, 10.0 * (time - 1.0))) + begin;
    }
    return ((change / 2.0) * ((-powr(2.0, (-10.0) * (time - 1.0))) + 2.0)) + begin;
}

static inline __attribute__((always_inline))
float Sinusoidal_easeInOut(thread const float& begin, thread const float& change, thread const float& duration, thread const float& time)
{
    return (((-change) / 2.0) * (cos((3.1415927410125732421875 * time) / duration) - 1.0)) + begin;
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
float4 crossFade(thread const float2& uv, thread const float& dissolve, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr)
{
    float2 param = uv;
    float2 param_1 = uv;
    return mix(getFromColor(param, fromTex, fromTexSmplr), getToColor(param_1, toTex, toTexSmplr), float4(dissolve));
}

static inline __attribute__((always_inline))
float4 transition(thread const float2& uv, texture2d<float> fromTex, sampler fromTexSmplr, texture2d<float> toTex, sampler toTexSmplr, constant buf& _186)
{
    float2 texCoord = uv / float2(1.0);
    float param = 0.25;
    float param_1 = 0.5;
    float param_2 = 1.0;
    float param_3 = _186.progress;
    float2 center = float2(Linear_ease(param, param_1, param_2, param_3), 0.5);
    float param_4 = 0.0;
    float param_5 = 1.0;
    float param_6 = 1.0;
    float param_7 = _186.progress;
    float _205 = Exponential_easeInOut(param_4, param_5, param_6, param_7);
    float dissolve = _205;
    float param_8 = 0.0;
    float param_9 = 0.4000000059604644775390625;
    float param_10 = 0.5;
    float param_11 = _186.progress;
    float strength = Sinusoidal_easeInOut(param_8, param_9, param_10, param_11);
    float4 color = float4(0.0);
    float total = 0.0;
    float2 toCenter = center - texCoord;
    float2 param_12 = uv;
    float offset = rand(param_12);
    for (float t = 0.0; t <= 14.0; t += 1.0)
    {
        float percent = (t + offset) / 14.0;
        float weight = 4.0 * (percent - (percent * percent));
        float2 param_13 = texCoord + ((toCenter * percent) * strength);
        float param_14 = dissolve;
        color += (crossFade(param_13, param_14, fromTex, fromTexSmplr, toTex, toTexSmplr) * weight);
        total += weight;
    }
    return color / float4(total);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _186 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 param = float2(in.qt_TexCoord0.x, 1.0 - in.qt_TexCoord0.y);
    out.fragColor = transition(param, fromTex, fromTexSmplr, toTex, toTexSmplr, _186) * _186.qt_Opacity;
    return out;
}

