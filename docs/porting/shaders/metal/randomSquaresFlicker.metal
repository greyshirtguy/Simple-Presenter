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
float random(thread const float2& at)
{
    return fract(sin(dot(at, float2(12.98980045318603515625, 78.233001708984375))) * 43758.546875);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _32 [[buffer(0)]], texture2d<float> fromTex [[texture(0)]], texture2d<float> toTex [[texture(1)]], sampler fromTexSmplr [[sampler(0)]], sampler toTexSmplr [[sampler(1)]])
{
    main0_out out = {};
    float strength = 1.0 - abs((2.0 * _32.progress) - 1.0);
    float2 square = floor(in.qt_TexCoord0 * float2(20.0, 20.0 / _32.ratio));
    float2 param = square + float2(31.0 * floor(_32.progress * 60.0));
    float lit = random(param);
    float4 color = mix(fromTex.sample(fromTexSmplr, in.qt_TexCoord0), toTex.sample(toTexSmplr, in.qt_TexCoord0), float4(_32.progress));
    float4 _85 = color;
    float _95 = color.w;
    float _100 = color.w;
    float3 _102 = fast::min(_85.xyz + float3(((lit * strength) * 0.5) * _95), float3(_100));
    color.x = _102.x;
    color.y = _102.y;
    color.z = _102.z;
    out.fragColor = color * _32.qt_Opacity;
    return out;
}

