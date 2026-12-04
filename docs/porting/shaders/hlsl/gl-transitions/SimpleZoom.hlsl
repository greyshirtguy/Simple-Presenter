cbuffer buf : register(b0)
{
    row_major float4x4 _74_qt_Matrix : packoffset(c0);
    float _74_qt_Opacity : packoffset(c4);
    float _74_progress : packoffset(c4.y);
    float _74_ratio : packoffset(c4.z);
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

static float nQuick;

float2 zoom(float2 uv, float amount)
{
    return 0.5f.xx + ((uv - 0.5f.xx) * (1.0f - amount));
}

float4 getFromColor(float2 uv)
{
    return fromTex.Sample(_fromTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 getToColor(float2 uv)
{
    return toTex.Sample(_toTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 transition(float2 uv)
{
    float2 param = uv;
    float param_1 = smoothstep(0.0f, nQuick, _74_progress);
    float2 param_2 = zoom(param, param_1);
    float2 param_3 = uv;
    return lerp(getFromColor(param_2), getToColor(param_3), smoothstep(nQuick - 0.20000000298023223876953125f, 1.0f, _74_progress).xxxx);
}

void frag_main()
{
    nQuick = 0.800000011920928955078125f;
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _74_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
