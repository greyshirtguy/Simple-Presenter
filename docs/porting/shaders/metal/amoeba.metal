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
    float4 options;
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
float random(thread const float2& at)
{
    return fract(sin(dot(at, float2(12.98980045318603515625, 78.233001708984375))) * 43758.546875);
}

static inline __attribute__((always_inline))
float _noise(thread const float2& at)
{
    float2 corner = floor(at);
    float2 within = fract(at);
    float2 blend = (within * within) * (float2(3.0) - (within * 2.0));
    float2 param = corner;
    float2 param_1 = corner + float2(1.0, 0.0);
    float2 param_2 = corner + float2(0.0, 1.0);
    float2 param_3 = corner + float2(1.0);
    return mix(mix(random(param), random(param_1), blend.x), mix(random(param_2), random(param_3), blend.x), blend.y);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _93 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 fromMiddle = in.qt_TexCoord0 - float2(0.5);
    float2 param = float2(fromMiddle.x * _93.ratio, fromMiddle.y) * _93.options.x;
    float lumps = _noise(param);
    float away = length(fromMiddle) / (0.5 + (0.5 * lumps));
    float reach = _93.progress * 1.4500000476837158203125;
    float outside = smoothstep(reach - 0.00999999977648258209228515625, reach, away);
    if (_93.progress <= 0.0)
    {
        outside = 1.0;
    }
    out.fragColor = mix(toTex.sample(toTexSmplr, in.qt_TexCoord0), fromTex.sample(fromTexSmplr, in.qt_TexCoord0), float4(outside)) * _93.qt_Opacity;
    return out;
}

