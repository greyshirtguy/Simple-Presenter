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
    float4 _32;
    if (c.w > 0.0f)
    {
        _32 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _32 = 0.0f.xxxx;
    }
    return _32;
}

float luma(float3 c)
{
    return dot(c, float3(0.2989999949932098388671875f, 0.58700001239776611328125f, 0.114000000059604644775390625f));
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float3 param_1 = c.xyz;
    float3 param_2 = lerp(_92_color1.xyz, _92_color2.xyz, luma(param_1).xxx);
    float param_3 = c.w;
    fragColor = premultiplied(param_2, param_3) * _92_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
