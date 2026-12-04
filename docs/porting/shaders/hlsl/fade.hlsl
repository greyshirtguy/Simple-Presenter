cbuffer buf : register(b0)
{
    row_major float4x4 _13_qt_Matrix : packoffset(c0);
    float _13_qt_Opacity : packoffset(c4);
    float _13_progress : packoffset(c4.y);
};

Texture2D<float4> fromTex : register(t0);
SamplerState _fromTex_sampler : register(s0);
Texture2D<float4> toTex : register(t1);
SamplerState _toTex_sampler : register(s1);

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

void frag_main()
{
    float4 _22;
    if (_13_progress < 0.5f)
    {
        _22 = fromTex.Sample(_fromTex_sampler, qt_TexCoord0) * (1.0f - (2.0f * _13_progress));
    }
    else
    {
        _22 = toTex.Sample(_toTex_sampler, qt_TexCoord0) * ((2.0f * _13_progress) - 1.0f);
    }
    float4 color = _22;
    fragColor = color * _13_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
