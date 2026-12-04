cbuffer buf : register(b0)
{
    row_major float4x4 _57_qt_Matrix : packoffset(c0);
    float _57_qt_Opacity : packoffset(c4);
    float _57_progress : packoffset(c4.y);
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

float4 drained(float4 color, float amount)
{
    float grey = dot(color.xyz, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    return float4(lerp(color.xyz, grey.xxx, amount.xxx), color.w);
}

void frag_main()
{
    float4 param = fromTex.Sample(_fromTex_sampler, qt_TexCoord0);
    float param_1 = smoothstep(0.0f, 0.4000000059604644775390625f, _57_progress);
    float4 going = drained(param, param_1);
    float4 param_2 = toTex.Sample(_toTex_sampler, qt_TexCoord0);
    float param_3 = smoothstep(0.0f, 0.4000000059604644775390625f, 1.0f - _57_progress);
    float4 coming = drained(param_2, param_3);
    fragColor = lerp(going, coming, _57_progress.xxxx) * _57_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
