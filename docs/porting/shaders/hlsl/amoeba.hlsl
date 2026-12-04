cbuffer buf : register(b0)
{
    row_major float4x4 _93_qt_Matrix : packoffset(c0);
    float _93_qt_Opacity : packoffset(c4);
    float _93_progress : packoffset(c4.y);
    float _93_ratio : packoffset(c4.z);
    float4 _93_options : packoffset(c5);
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

float random(float2 at)
{
    return frac(sin(dot(at, float2(12.98980045318603515625f, 78.233001708984375f))) * 43758.546875f);
}

float _noise(float2 at)
{
    float2 corner = floor(at);
    float2 within = frac(at);
    float2 blend = (within * within) * (3.0f.xx - (within * 2.0f));
    float2 param = corner;
    float2 param_1 = corner + float2(1.0f, 0.0f);
    float2 param_2 = corner + float2(0.0f, 1.0f);
    float2 param_3 = corner + 1.0f.xx;
    return lerp(lerp(random(param), random(param_1), blend.x), lerp(random(param_2), random(param_3), blend.x), blend.y);
}

void frag_main()
{
    float2 fromMiddle = qt_TexCoord0 - 0.5f.xx;
    float2 param = float2(fromMiddle.x * _93_ratio, fromMiddle.y) * _93_options.x;
    float lumps = _noise(param);
    float away = length(fromMiddle) / (0.5f + (0.5f * lumps));
    float reach = _93_progress * 1.4500000476837158203125f;
    float outside = smoothstep(reach - 0.00999999977648258209228515625f, reach, away);
    if (_93_progress <= 0.0f)
    {
        outside = 1.0f;
    }
    fragColor = lerp(toTex.Sample(_toTex_sampler, qt_TexCoord0), fromTex.Sample(_fromTex_sampler, qt_TexCoord0), outside.xxxx) * _93_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
