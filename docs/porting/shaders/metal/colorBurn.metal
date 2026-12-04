#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float4 tint;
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
float4 burnt(thread const float4& color, thread const float& amount, constant buf& _22)
{
    return float4(fast::min(color.xyz + (((_22.tint.xyz * amount) * _22.tint.w) * color.w), float3(color.w)), color.w);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _22 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float flash = 1.0 - abs((2.0 * _22.progress) - 1.0);
    float4 param = fromTex.sample(fromTexSmplr, in.qt_TexCoord0);
    float param_1 = flash;
    float4 going = burnt(param, param_1, _22) * fast::clamp(2.0 * (1.0 - _22.progress), 0.0, 1.0);
    float4 param_2 = toTex.sample(toTexSmplr, in.qt_TexCoord0);
    float param_3 = flash;
    float4 coming = burnt(param_2, param_3, _22) * fast::clamp(2.0 * _22.progress, 0.0, 1.0);
    out.fragColor = fast::min(going + coming, float4(1.0)) * _22.qt_Opacity;
    return out;
}

