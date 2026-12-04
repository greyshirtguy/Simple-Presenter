cbuffer buf : register(b0)
{
    row_major float4x4 _54_qt_Matrix : packoffset(c0);
    float _54_qt_Opacity : packoffset(c4);
    float _54_progress : packoffset(c4.y);
    float2 _54_direction : packoffset(c4.z);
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

float4 getFromColor(float2 uv)
{
    return fromTex.Sample(_fromTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 getToColor(float2 uv)
{
    return toTex.Sample(_toTex_sampler, float2(uv.x, 1.0f - uv.y));
}

float4 transition(float2 p)
{
    float2 v = normalize(float2(_54_direction.x, -_54_direction.y));
    v /= (abs(v.x) + abs(v.y)).xx;
    float d = (v.x * 0.5f) + (v.y * 0.5f);
    float offset = 1.0f;
    float pr = smoothstep(-offset, 0.0f, ((v.x * p.x) + (v.y * p.y)) - ((d - 0.5f) + (_54_progress * (1.0f + offset))));
    float2 squarep = frac(p * 10.0f.xx);
    float2 squaremin = (pr / 2.0f).xx;
    float2 squaremax = (1.0f - (pr / 2.0f)).xx;
    float a = ((((1.0f - step(_54_progress, 0.0f)) * step(squaremin.x, squarep.x)) * step(squaremin.y, squarep.y)) * step(squarep.x, squaremax.x)) * step(squarep.y, squaremax.y);
    float2 param = p;
    float2 param_1 = p;
    return lerp(getFromColor(param), getToColor(param_1), a.xxxx);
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
