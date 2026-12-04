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
float random(thread const float2& at)
{
    return fract(sin(dot(at, float2(12.98980045318603515625, 78.233001708984375))) * 43758.546875);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _31 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float swell = sin(3.1415927410125732421875 * _31.progress);
    swell *= swell;
    float2 param = in.qt_TexCoord0;
    float zoom = 1.0 - ((0.1599999964237213134765625 * swell) * mix(0.550000011920928955078125, 1.0, random(param)));
    float2 uv = ((in.qt_TexCoord0 - float2(0.5)) * zoom) + float2(0.5);
    out.fragColor = mix(fromTex.sample(fromTexSmplr, uv), toTex.sample(toTexSmplr, uv), float4(_31.progress)) * _31.qt_Opacity;
    return out;
}

