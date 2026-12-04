cbuffer buf : register(b0)
{
    row_major float4x4 _66_qt_Matrix : packoffset(c0);
    float _66_qt_Opacity : packoffset(c4);
    float _66_progress : packoffset(c4.y);
    float _66_ratio : packoffset(c4.z);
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

float mod(float x, float y)
{
    return x - y * floor(x / y);
}

float2 mod(float2 x, float2 y)
{
    return x - y * floor(x / y);
}

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x / y);
}

float4 mod(float4 x, float4 y)
{
    return x - y * floor(x / y);
}

float4 getToColor(float2 uv)
{
    return toTex.Sample(_toTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 getFromColor(float2 uv)
{
    return fromTex.Sample(_fromTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 transition(float2 uv)
{
    float2 p = uv / 1.0f.xx;
    float circPos = atan2(p.y - 0.5f, p.x - 0.5f) + (_66_progress * 2.0f);
    float modPos = mod(circPos, 0.78537499904632568359375f);
    float signed = sign(_66_progress - modPos);
    float2 param = p;
    float2 param_1 = p;
    return lerp(getToColor(param), getFromColor(param_1), step(signed, 0.5f).xxxx);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _66_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
