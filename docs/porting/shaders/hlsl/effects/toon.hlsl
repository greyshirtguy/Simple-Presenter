cbuffer buf : register(b0)
{
    row_major float4x4 _92_qt_Matrix : packoffset(c0);
    float _92_qt_Opacity : packoffset(c4);
    float _92_time : packoffset(c4.y);
    float2 _92_size : packoffset(c4.z);
    float4 _92_values : packoffset(c5);
    float4 _92_more : packoffset(c6);
    float4 _92_color1 : packoffset(c7);
    float4 _92_color2 : packoffset(c8);
};

Texture2D<float4> source : register(t0);
SamplerState _source_sampler : register(s0);

static float2 qt_TexCoord0;
static float4 fragColor;

struct SPIRV_Cross_Input
{
    float2 qt_TexCoord0 : TEXCOORD0;
};

struct SPIRV_Cross_Output
{
    float4 fragColor : SV_Target0;
};

float4 straight(float4 c)
{
    float4 _38;
    if (c.w > 0.0f)
    {
        _38 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _38 = 0.0f.xxxx;
    }
    return _38;
}

float luma(float3 c)
{
    return dot(c, float3(0.2989999949932098388671875f, 0.58700001239776611328125f, 0.114000000059604644775390625f));
}

float at(float2 offset)
{
    float3 param = source.Sample(_source_sampler, qt_TexCoord0 + (offset / _92_size)).xyz;
    return luma(param);
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float levels = max(1.0f, floor(_92_values.x + 0.5f));
    float3 flat_ = floor((c.xyz * levels) + 0.5f.xxx) / levels.xxx;
    float3 param_1 = flat_;
    flat_ = lerp(luma(param_1).xxx, flat_, (0.5f + _92_values.y).xxx);
    float2 param_2 = float2(1.0f, 0.0f);
    float2 param_3 = float2(-1.0f, 0.0f);
    float gx = at(param_2) - at(param_3);
    float2 param_4 = float2(0.0f, 1.0f);
    float2 param_5 = float2(0.0f, -1.0f);
    float gy = at(param_4) - at(param_5);
    float outline = smoothstep(0.1500000059604644775390625f, 0.300000011920928955078125f, length(float2(gx, gy)));
    float3 param_6 = flat_ * (1.0f - outline);
    float param_7 = c.w;
    fragColor = premultiplied(param_6, param_7) * _92_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
