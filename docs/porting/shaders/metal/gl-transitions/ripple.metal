#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float progress;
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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _28 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float2 uv = in.qt_TexCoord0;
    float2 dir = uv - float2(0.5);
    float dist = length(dir);
    float2 offset = (dir * (sin(((_28.progress * dist) * _28.options.x) - (_28.progress * _28.options.y)) + 0.5)) / float2(30.0);
    offset *= fast::min(_28.progress * 8.0, 1.0);
    out.fragColor = mix(fromTex.sample(fromTexSmplr, (uv + offset)), toTex.sample(toTexSmplr, uv), float4(smoothstep(0.20000000298023223876953125, 1.0, _28.progress))) * _28.qt_Opacity;
    return out;
}

