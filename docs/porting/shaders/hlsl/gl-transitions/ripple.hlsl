cbuffer buf : register(b0)
{
    row_major float4x4 _28_qt_Matrix : packoffset(c0);
    float _28_qt_Opacity : packoffset(c4);
    float _28_progress : packoffset(c4.y);
    float4 _28_options : packoffset(c5);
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
    float2 uv = qt_TexCoord0;
    float2 dir = uv - 0.5f.xx;
    float dist = length(dir);
    float2 offset = (dir * (sin(((_28_progress * dist) * _28_options.x) - (_28_progress * _28_options.y)) + 0.5f)) / 30.0f.xx;
    offset *= min(_28_progress * 8.0f, 1.0f);
    fragColor = lerp(fromTex.Sample(_fromTex_sampler, uv + offset), toTex.Sample(_toTex_sampler, uv), smoothstep(0.20000000298023223876953125f, 1.0f, _28_progress).xxxx) * _28_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
