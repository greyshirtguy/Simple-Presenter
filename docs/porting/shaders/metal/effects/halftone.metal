#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of the GLSL radians() function
template<typename T>
inline T radians(T d)
{
    return d * T(0.01745329251);
}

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
    float4 _40;
    if (c.w > 0.0)
    {
        _40 = float4(c.xyz / float3(c.w), c.w);
    }
    else
    {
        _40 = float4(0.0);
    }
    return _40;
}

static inline __attribute__((always_inline))
float perPixel(constant buf& _77)
{
    return fast::max(_77.size.y, 1.0) / 1080.0;
}

static inline __attribute__((always_inline))
float screen(thread const float& amount, thread const float& _degrees, thread const float2& px, thread const float& softness, constant buf& _77)
{
    float a = radians(_degrees);
    float2 turned = float2x2(float2(cos(a), -sin(a)), float2(sin(a), cos(a))) * px;
    float cell = fast::max(3.0, 7.0 * perPixel(_77));
    float2 local = (fract(turned / float2(cell)) - float2(0.5)) * cell;
    float radius = (sqrt(fast::clamp(amount, 0.0, 1.0)) * cell) * 0.707099974155426025390625;
    return 1.0 - smoothstep(radius - softness, radius + softness, length(local));
}

static inline __attribute__((always_inline))
float4 premultiplied(thread const float3& rgb, thread const float& a)
{
    return float4(fast::clamp(rgb, float3(0.0), float3(1.0)) * a, a);
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _77 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float4 param = source.sample(sourceSmplr, in.qt_TexCoord0);
    float4 c = straight(param);
    float3 cmy = float3(1.0) - c.xyz;
    float black = fast::min(cmy.x, fast::min(cmy.y, cmy.z)) * fast::clamp(_77.values.y * 0.5, 0.0, 1.0);
    cmy = fast::clamp(cmy - float3(black * fast::clamp(_77.values.z, 0.0, 1.0)), float3(0.0), float3(1.0));
    float2 px = in.qt_TexCoord0 * _77.size;
    float softness = mix(1.60000002384185791015625, 0.25, fast::clamp(_77.values.x, 0.0, 1.0));
    float param_1 = cmy.x;
    float param_2 = 15.0;
    float2 param_3 = px;
    float param_4 = softness;
    float param_5 = cmy.y;
    float param_6 = 75.0;
    float2 param_7 = px;
    float param_8 = softness;
    float param_9 = cmy.z;
    float param_10 = 0.0;
    float2 param_11 = px;
    float param_12 = softness;
    float3 inks = float3(screen(param_1, param_2, param_3, param_4, _77), screen(param_5, param_6, param_7, param_8, _77), screen(param_9, param_10, param_11, param_12, _77));
    float param_13 = black;
    float param_14 = 45.0;
    float2 param_15 = px;
    float param_16 = softness;
    float3 rgb = (float3(1.0) - inks) * (1.0 - screen(param_13, param_14, param_15, param_16, _77));
    float3 param_17 = rgb;
    float param_18 = c.w;
    out.fragColor = premultiplied(param_17, param_18) * _77.qt_Opacity;
    return out;
}

