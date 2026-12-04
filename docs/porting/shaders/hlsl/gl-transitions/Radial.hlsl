cbuffer buf : register(b0)
{
    row_major float4x4 _71_qt_Matrix : packoffset(c0);
    float _71_qt_Opacity : packoffset(c4);
    float _71_progress : packoffset(c4.y);
    float _71_ratio : packoffset(c4.z);
};

Texture2D<float4> fromTex : register(t0);
SamplerState _fromTex_sampler : register(s0);
Texture2D<float4> toTex : register(t1);
SamplerState _toTex_sampler : register(s1);

static float4 fragColor;
static float2 qt_TexCoord0;

struct SPIRV_Cross_Input
{
    float2 qt_TexCoord0 : TEXCOORD0;
};

struct SPIRV_Cross_Output
{
    float4 fragColor : SV_Target0;
};

float4 getToColor(float2 uv)
{
    return toTex.Sample(_toTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 getFromColor(float2 uv)
{
    return fromTex.Sample(_fromTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 transition(float2 p)
{
    float2 rp = (p * 2.0f) - 1.0f.xx;
    float2 param = p;
    float2 param_1 = p;
    return lerp(getToColor(param), getFromColor(param_1), smoothstep(0.0f, 1.0f, atan2(rp.y, rp.x) - (((_71_progress - 0.5f) * 3.1415927410125732421875f) * 2.7000000476837158203125f)).xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _71_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
