#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct buf
{
    float4x4 qt_Matrix;
    float qt_Opacity;
    float2 size;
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
float3 pixel(thread const float& column, thread const float& row, texture2d<float> source, sampler sourceSmplr, constant buf& _37)
{
    return source.sample(sourceSmplr, float2((column + 0.5) / _37.size.x, (row + 0.5) / _37.size.y)).xyz;
}

static inline __attribute__((always_inline))
float brightness(thread const float3& colour)
{
    return 0.062745101749897003173828125 + (dot(colour, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) * 0.8588235378265380859375);
}

static inline __attribute__((always_inline))
float2 colourOf(thread const float& column, thread const float& row, texture2d<float> source, sampler sourceSmplr, constant buf& _37)
{
    float param = column;
    float param_1 = row;
    float param_2 = column + 1.0;
    float param_3 = row;
    float param_4 = column;
    float param_5 = row + 1.0;
    float param_6 = column + 1.0;
    float param_7 = row + 1.0;
    float3 colour = (((pixel(param, param_1, source, sourceSmplr, _37) + pixel(param_2, param_3, source, sourceSmplr, _37)) + pixel(param_4, param_5, source, sourceSmplr, _37)) + pixel(param_6, param_7, source, sourceSmplr, _37)) * 0.25;
    return float2(0.501960813999176025390625 + (dot(colour, float3(-0.11457200348377227783203125, -0.385428011417388916015625, 0.5)) * 0.878431379795074462890625), 0.501960813999176025390625 + (dot(colour, float3(0.5, -0.454153001308441162109375, -0.045846998691558837890625)) * 0.878431379795074462890625));
}

fragment main0_out main0(main0_in in [[stage_in]], constant buf& _37 [[buffer(0)]], texture2d<float> source [[texture(0)]], sampler sourceSmplr [[sampler(0)]])
{
    main0_out out = {};
    float column = floor((in.qt_TexCoord0.x * _37.size.x) * 0.25);
    float row = floor((in.qt_TexCoord0.y * _37.size.y) * 1.5);
    float first = column * 4.0;
    if (row < _37.size.y)
    {
        float param = first;
        float param_1 = row;
        float3 param_2 = pixel(param, param_1, source, sourceSmplr, _37);
        float param_3 = first + 1.0;
        float param_4 = row;
        float3 param_5 = pixel(param_3, param_4, source, sourceSmplr, _37);
        float param_6 = first + 2.0;
        float param_7 = row;
        float3 param_8 = pixel(param_6, param_7, source, sourceSmplr, _37);
        float param_9 = first + 3.0;
        float param_10 = row;
        float3 param_11 = pixel(param_9, param_10, source, sourceSmplr, _37);
        out.fragColor = float4(brightness(param_2), brightness(param_5), brightness(param_8), brightness(param_11));
    }
    else
    {
        float top = (row - _37.size.y) * 2.0;
        float param_12 = first;
        float param_13 = top;
        float param_14 = first + 2.0;
        float param_15 = top;
        out.fragColor = float4(colourOf(param_12, param_13, source, sourceSmplr, _37), colourOf(param_14, param_15, source, sourceSmplr, _37));
    }
    return out;
}

