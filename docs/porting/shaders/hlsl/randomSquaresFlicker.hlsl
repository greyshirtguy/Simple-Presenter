cbuffer buf : register(b0)
{
    row_major float4x4 _32_qt_Matrix : packoffset(c0);
    float _32_qt_Opacity : packoffset(c4);
    float _32_progress : packoffset(c4.y);
    float _32_ratio : packoffset(c4.z);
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

float random(float2 at)
{
    return frac(sin(dot(at, float2(12.98980045318603515625f, 78.233001708984375f))) * 43758.546875f);
}

void frag_main()
{
    float strength = 1.0f - abs((2.0f * _32_progress) - 1.0f);
    float2 square = floor(qt_TexCoord0 * float2(20.0f, 20.0f / _32_ratio));
    float2 param = square + (31.0f * floor(_32_progress * 60.0f)).xx;
    float lit = random(param);
    float4 color = lerp(fromTex.Sample(_fromTex_sampler, qt_TexCoord0), toTex.Sample(_toTex_sampler, qt_TexCoord0), _32_progress.xxxx);
    float4 _85 = color;
    float _95 = color.w;
    float _100 = color.w;
    float3 _102 = min(_85.xyz + (((lit * strength) * 0.5f) * _95).xxx, _100.xxx);
    color.x = _102.x;
    color.y = _102.y;
    color.z = _102.z;
    fragColor = color * _32_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
