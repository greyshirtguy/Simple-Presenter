#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float across;
    float backwards;
    float repeating;
    float room;
    float words;
    float cycle;
    float begin;
    float travelled;
    float bleed;
    float span;
    float spanTexture;
    float fadeStart;
    float fadeEnd;
};

struct main0_out
{
    float4 fragColor [[color(0)]];
};

struct main0_in
{
    float2 qt_TexCoord0 [[user(locn0)]];
};

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _13 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float _22;
    if (_13.across > 0.5)
    {
        _22 = in.qt_TexCoord0.x;
    }
    else
    {
        _22 = in.qt_TexCoord0.y;
    }
    float along = _22;
    float _42;
    if (_13.across > 0.5)
    {
        _42 = in.qt_TexCoord0.y;
    }
    else
    {
        _42 = in.qt_TexCoord0.x;
    }
    float athwart = _42;
    float _56;
    if (_13.backwards > 0.5)
    {
        _56 = 1.0 - along;
    }
    else
    {
        _56 = along;
    }
    float c = _56 * _13.room;
    float u = (c - _13.begin) + _13.travelled;
    float _84;
    if (_13.repeating > 0.5)
    {
        _84 = floor((u + _13.bleed) / _13.cycle);
    }
    else
    {
        _84 = 0.0;
    }
    float i = _84;
    float local = u - (i * _13.cycle);
    bool _109 = i >= 0.0;
    bool _117;
    if (_109)
    {
        _117 = local > (-_13.bleed);
    }
    else
    {
        _117 = _109;
    }
    bool _128;
    if (_117)
    {
        _128 = local < (_13.words + _13.bleed);
    }
    else
    {
        _128 = _117;
    }
    float shown = float(_128);
    if (_13.backwards > 0.5)
    {
        local = _13.words - local;
    }
    float s = (local + _13.bleed) / (_13.words + (2.0 * _13.bleed));
    float t = ((athwart * _13.span) + ((_13.spanTexture - _13.span) * 0.5)) / _13.spanTexture;
    float2 _174;
    if (_13.across > 0.5)
    {
        _174 = float2(s, t);
    }
    else
    {
        _174 = float2(t, s);
    }
    float2 at = _174;
    float feather = smoothstep(0.0, fast::max(_13.fadeStart, 9.9999997473787516355514526367188e-05), along) * smoothstep(0.0, fast::max(_13.fadeEnd, 9.9999997473787516355514526367188e-05), 1.0 - along);
    out.fragColor = ((source.sample(sourceSmplr, fast::clamp(at, float2(0.0), float2(1.0))) * shown) * feather) * _13.qt_Opacity;
    return out;
}

