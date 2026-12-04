cbuffer buf : register(b0)
{
    row_major float4x4 _20_qt_Matrix : packoffset(c0);
    float _20_qt_Opacity : packoffset(c4);
    float _20_progress : packoffset(c4.y);
    float _20_ratio : packoffset(c4.z);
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
    float2 fromMiddle = (qt_TexCoord0 - 0.5f.xx) * float2(_20_ratio, 1.0f);
    float corner = 0.5f * length(float2(_20_ratio, 1.0f));
    float away = length(fromMiddle) / corner;
    float reach = 1.2999999523162841796875f * _20_progress;
    float rim = 0.5f * _20_progress;
    float4 going = fromTex.Sample(_fromTex_sampler, qt_TexCoord0);
    float4 color = going;
    if (away < reach)
    {
        color = toTex.Sample(_toTex_sampler, qt_TexCoord0);
    }
    else
    {
        if (away < (reach + rim))
        {
            float through = (away - reach) / rim;
            float drawnFrom = reach + ((rim * through) * through);
            float2 uv = 0.5f.xx + ((fromMiddle * (drawnFrom / away)) / float2(_20_ratio, 1.0f));
            color = lerp(toTex.Sample(_toTex_sampler, uv), going, smoothstep(0.0f, 1.0f, through).xxxx);
        }
    }
    fragColor = color * _20_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
