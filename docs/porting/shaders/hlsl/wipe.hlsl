cbuffer buf : register(b0)
{
    row_major float4x4 _20_qt_Matrix : packoffset(c0);
    float _20_qt_Opacity : packoffset(c4);
    float _20_progress : packoffset(c4.y);
    float2 _20_direction : packoffset(c4.z);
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
    float across = (dot(qt_TexCoord0 - 0.5f.xx, _20_direction) / max(abs(_20_direction.x) + abs(_20_direction.y), 1.0f)) + 0.5f;
    float edge = _20_progress * 1.10000002384185791015625f;
    float ahead = smoothstep(edge - 0.100000001490116119384765625f, edge, across);
    fragColor = lerp(toTex.Sample(_toTex_sampler, qt_TexCoord0), fromTex.Sample(_fromTex_sampler, qt_TexCoord0), ahead.xxxx) * _20_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
