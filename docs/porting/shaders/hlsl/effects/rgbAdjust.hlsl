cbuffer buf : register(b0)
{
    row_major float4x4 _82_qt_Matrix : packoffset(c0);
    float _82_qt_Opacity : packoffset(c4);
    float _82_time : packoffset(c4.y);
    float2 _82_size : packoffset(c4.z);
    float4 _82_values : packoffset(c5);
    float4 _82_more : packoffset(c6);
    float4 _82_color1 : packoffset(c7);
    float4 _82_color2 : packoffset(c8);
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
    float4 _28;
    if (c.w > 0.0f)
    {
        _28 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _28 = 0.0f.xxxx;
    }
    return _28;
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float3 param_1 = c.xyz * _82_values.xyz;
    float param_2 = c.w;
    fragColor = premultiplied(param_1, param_2) * _82_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
