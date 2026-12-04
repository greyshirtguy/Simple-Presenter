#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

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
float4 changed(thread const float4& color, thread const float& amount)
{
    return float4(fast::min(color.xyz + float3(amount * color.w), float3(color.w)), color.w);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _53 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float4 param = fromTex.sample(fromTexSmplr, in.qt_TexCoord0);
    float param_1 = fast::clamp(2.0 * _53.progress, 0.0, 1.0);
    float4 going = changed(param, param_1);
    float4 param_2 = toTex.sample(toTexSmplr, in.qt_TexCoord0);
    float param_3 = fast::clamp(2.0 * (1.0 - _53.progress), 0.0, 1.0);
    float4 coming = changed(param_2, param_3);
    out.fragColor = mix(going, coming, float4(_53.progress)) * _53.qt_Opacity;
    return out;
}

