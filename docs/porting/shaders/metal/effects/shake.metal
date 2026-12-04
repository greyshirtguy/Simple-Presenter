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
float hash(thread const float2& p)
{
    return fract(sin(dot(p, float2(127.09999847412109375, 311.70001220703125))) * 43758.546875);
}

static inline __attribute__((always_inline))
float4 inside(thread const float2& uv, texture2d<float> source, sampler sourceSmplr)
{
    bool _36 = uv.x < 0.0;
    bool _44;
    if (!_36)
    {
        _44 = uv.y < 0.0;
    }
    else
    {
        _44 = _36;
    }
    bool _52;
    if (!_44)
    {
        _52 = uv.x > 1.0;
    }
    else
    {
        _52 = _44;
    }
    bool _59;
    if (!_52)
    {
        _59 = uv.y > 1.0;
    }
    else
    {
        _59 = _52;
    }
    float4 _61;
    if (_59)
    {
        _61 = float4(0.0);
    }
    else
    {
        _61 = source.sample(sourceSmplr, uv);
    }
    return _61;
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _80 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float jolt = floor(_80.time * (2.0 + (_80.values.x * 28.0)));
    float2 param = float2(jolt, 1.2999999523162841796875);
    float2 param_1 = float2(jolt, 7.900000095367431640625);
    float2 off = ((float2(hash(param), hash(param_1)) - float2(0.5)) * _80.values.y) * 0.0599999986588954925537109375;
    float2 param_2 = in.qt_TexCoord0 + off;
    out.fragColor = inside(param_2, source, sourceSmplr) * _80.qt_Opacity;
    return out;
}

