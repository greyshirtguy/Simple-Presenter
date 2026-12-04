#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float time;
    float2 size;
    float4 values;
    float4 more;
    float4 color1;
    float4 color2;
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
float4 straight(thread const float4& c)
{
    float4 _38;
    if (c.w > 0.0)
    {
        _38 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _38 = float4(0.0);
    }
    return _38;
}

static inline __attribute__((always_inline))
float luma(thread const float3& c)
{
    return dot(c, float3(0.2989999949932098388671875, 0.58700001239776611328125, 0.114000000059604644775390625));
}

static inline __attribute__((always_inline))
float at(thread const float2& offset, texture2d<float> source, sampler sourceSmplr, thread float2& qt_TexCoord0, constant buf& _92)
{
    float3 param = source.sample(sourceSmplr, (qt_TexCoord0 + (offset / _92.size))).xyz;
    return luma(param);
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _92 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float2 param_1 = float2(-1.0);
    float tl = at(param_1, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_2 = float2(0.0, -1.0);
    float t = at(param_2, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_3 = float2(1.0, -1.0);
    float tr = at(param_3, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_4 = float2(-1.0, 0.0);
    float l = at(param_4, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_5 = float2(1.0, 0.0);
    float r = at(param_5, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_6 = float2(-1.0, 1.0);
    float bl = at(param_6, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_7 = float2(0.0, 1.0);
    float b = at(param_7, source, sourceSmplr, in.qt_TexCoord0, _92);
    float2 param_8 = float2(1.0);
    float br = at(param_8, source, sourceSmplr, in.qt_TexCoord0, _92);
    float gx = ((((tr + (2.0 * r)) + br) - tl) - (2.0 * l)) - bl;
    float gy = ((((bl + (2.0 * b)) + br) - tl) - (2.0 * t)) - tr;
    float edge = fast::clamp(length(float2(gx, gy)) * 1.5, 0.0, 1.0);
    float3 line = mix(float3(1.0), c.xyz, float3(fast::clamp(_92.values.y, 0.0, 1.0))) * edge;
    float3 param_9 = mix(c.xyz, line, float3(fast::clamp(_92.values.x, 0.0, 1.0)));
    float param_10 = c.w;
    out.fragColor = premultiplied(param_9, param_10) * _92.qt_Opacity;
    return out;
}

