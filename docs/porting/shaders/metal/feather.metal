#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float kind;
    float corner;
    float feather;
    float2 extent;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _14 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float2 halfExtent = _14.extent * 0.5;
    float2 place = (in.qt_TexCoord0 - float2(0.5)) * _14.extent;
    float inside;
    if (_14.kind > 1.5)
    {
        inside = (1.0 - length(place / halfExtent)) * fast::min(halfExtent.x, halfExtent.y);
    }
    else
    {
        float _62;
        if (_14.kind > 0.5)
        {
            _62 = _14.corner;
        }
        else
        {
            _62 = 0.0;
        }
        float radius = _62;
        float2 beyond = (abs(place) - halfExtent) + float2(radius);
        inside = (radius - length(fast::max(beyond, float2(0.0)))) - fast::min(fast::max(beyond.x, beyond.y), 0.0);
    }
    out.fragColor = (source.sample(sourceSmplr, in.qt_TexCoord0) * smoothstep(0.0, fast::max(_14.feather, 0.001000000047497451305389404296875), inside)) * _14.qt_Opacity;
    return out;
}

