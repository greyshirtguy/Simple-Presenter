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
float perPixel(constant buf& _81)
{
    return fast::max(_81.size.y, 1.0) / 1080.0;
}

static inline __attribute__((always_inline))
float4 straight(thread const float4& c)
{
    float4 _35;
    if (c.w > 0.0)
    {
        _35 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _35 = float4(0.0);
    }
    return _35;
}

static inline __attribute__((always_inline))
float luma(thread const float3& c)
{
    return dot(c, float3(0.2989999949932098388671875, 0.58700001239776611328125, 0.114000000059604644775390625));
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _81 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float cell = fast::max(2.0, mix(4.0, 32.0, fast::clamp(_81.values.x, 0.0, 1.0)) * perPixel(_81));
    float2 px = in.qt_TexCoord0 * _81.size;
    float2 centre = (floor(px / float2(cell)) + float2(0.5)) * cell;
    float4 param = source.sample(sourceSmplr, (centre / _81.size));
    float4 c = straight(param);
    float3 param_1 = c.xyz;
    float radius = (sqrt(luma(param_1)) * cell) * 0.550000011920928955078125;
    float _dot = 1.0 - smoothstep(radius - 1.0, radius + 0.5, length(px - centre));
    float3 param_2 = c.xyz;
    float3 ink = mix(float3(luma(param_2)), c.xyz, float3(fast::clamp(_81.values.y, 0.0, 1.0)));
    float3 param_3 = ink * _dot;
    float param_4 = c.w;
    out.fragColor = premultiplied(param_3, param_4) * _81.qt_Opacity;
    return out;
}

