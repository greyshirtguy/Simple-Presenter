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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _14 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float _25;
    if (_14.values.y > 0.0)
    {
        _25 = 0.85000002384185791015625 + (0.1500000059604644775390625 * sin((_14.time * _14.values.y) * 3.0));
    }
    else
    {
        _25 = 1.0;
    }
    float pulse = _25;
    float samples = fast::clamp(_14.values.z, 1.0, 24.0);
    float2 _step = (((in.qt_TexCoord0 - float2(0.5)) * 0.5) * pulse) / float2(samples);
    float2 uv = in.qt_TexCoord0;
    float4 sum = float4(0.0);
    float weight = 1.0;
    float total = 0.0;
    for (int i = 0; i < 24; i++)
    {
        if (float(i) >= samples)
        {
            break;
        }
        sum += (source.sample(sourceSmplr, uv) * weight);
        total += weight;
        weight *= _14.values.w;
        uv -= _step;
    }
    out.fragColor = mix(source.sample(sourceSmplr, in.qt_TexCoord0), sum / float4(fast::max(total, 9.9999997473787516355514526367188e-05)), float4(fast::clamp(_14.values.x, 0.0, 1.0))) * _14.qt_Opacity;
    return out;
}

