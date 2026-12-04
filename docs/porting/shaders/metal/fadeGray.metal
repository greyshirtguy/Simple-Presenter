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
float4 drained(thread const float4& color, thread const float& amount)
{
    float grey = dot(color.xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    return float4(mix(color.xyz, float3(grey), float3(amount)), color.w);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _57 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float4 param = fromTex.sample(fromTexSmplr, in.qt_TexCoord0);
    float param_1 = smoothstep(0.0, 0.4000000059604644775390625, _57.progress);
    float4 going = drained(param, param_1);
    float4 param_2 = toTex.sample(toTexSmplr, in.qt_TexCoord0);
    float param_3 = smoothstep(0.0, 0.4000000059604644775390625, 1.0 - _57.progress);
    float4 coming = drained(param_2, param_3);
    out.fragColor = mix(going, coming, float4(_57.progress)) * _57.qt_Opacity;
    return out;
}

