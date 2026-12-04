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

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _38 [[buffer(0)]], texture2d<float> toTex [[texture(0)]], texture2d<float> fromTex [[texture(1)]], sampler toTexSmplr [[sampler(0)]], sampler fromTexSmplr [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    main0_out out = {};
    float2 param = floor(gl_FragCoord.xy);
    bool changed = random(param) < _38.progress;
    float4 _49;
    if (changed)
    {
        _49 = toTex.sample(toTexSmplr, in.qt_TexCoord0);
    }
    else
    {
        _49 = fromTex.sample(fromTexSmplr, in.qt_TexCoord0);
    }
    out.fragColor = _49 * _38.qt_Opacity;
    return out;
}

