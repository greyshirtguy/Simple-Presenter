cbuffer buf : register(b0)
{
    row_major float4x4 _54_qt_Matrix : packoffset(c0);
    float _54_qt_Opacity : packoffset(c4);
    float _54_progress : packoffset(c4.y);
    float4 _54_options : packoffset(c5);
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
    float inv = 1.0f - _54_progress;
    float2 disp = float2(cos(_54_options.x * p.x), sin(_54_options.x * p.y)) * _54_options.y;
    float2 param = p + (disp * inv);
    float4 texTo = getToColor(param);
    float2 param_1 = p + (disp * _54_progress);
    float4 middle = getFromColor(param_1);
    float2 param_2 = p + ((disp * _54_progress) * (1.0f - _54_options.z));
    float2 param_3 = p + ((disp * _54_progress) * (1.0f + _54_options.z));
    float4 texFrom = float4(getFromColor(param_2).x, middle.y, getFromColor(param_3).z, middle.w);
    return (texTo * _54_progress) + (texFrom * inv);
}

void frag_main()
{
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _54_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
