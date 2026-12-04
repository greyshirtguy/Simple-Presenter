cbuffer buf : register(b0)
{
    row_major float4x4 _22_qt_Matrix : packoffset(c0);
    float _22_qt_Opacity : packoffset(c4);
    float _22_progress : packoffset(c4.y);
};

Texture2D<float4> toTex : register(t0);
SamplerState _toTex_sampler : register(s0);
Texture2D<float4> fromTex : register(t1);
SamplerState _fromTex_sampler : register(s1);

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
    float fromMiddle = length(qt_TexCoord0 - 0.5f.xx);
    float opened = _22_progress * 0.769999980926513671875f;
    float outside = smoothstep(opened - 0.0500000007450580596923828125f, opened, fromMiddle);
    if (_22_progress <= 0.0f)
    {
        outside = 1.0f;
    }
    fragColor = lerp(toTex.Sample(_toTex_sampler, qt_TexCoord0), fromTex.Sample(_fromTex_sampler, qt_TexCoord0), outside.xxxx) * _22_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
