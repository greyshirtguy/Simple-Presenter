cbuffer buf : register(b0)
{
    row_major float4x4 _25_qt_Matrix : packoffset(c0);
    float _25_qt_Opacity : packoffset(c4);
    float _25_progress : packoffset(c4.y);
    float _25_ratio : packoffset(c4.z);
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

static float d;
static float dist;
static float2 squareSize;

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
    float2 _92;
    if (dist > 0.0f)
    {
        _92 = (floor(uv / squareSize) + 0.5f.xx) * squareSize;
    }
    else
    {
        _92 = uv;
    }
    float2 p = _92;
    float2 param = p;
    float2 param_1 = p;
    return lerp(getFromColor(param), getToColor(param_1), _25_progress.xxxx);
}

void frag_main()
{
    d = min(_25_progress, 1.0f - _25_progress);
    float _40;
    if (true)
    {
        _40 = ceil(d * 50.0f) / 50.0f;
    }
    else
    {
        _40 = d;
    }
    dist = _40;
    squareSize = (2.0f * dist).xx / 20.0f.xx;
    float2 param = float2(qt_TexCoord0.x, 1.0f - qt_TexCoord0.y);
    fragColor = transition(param) * _25_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
