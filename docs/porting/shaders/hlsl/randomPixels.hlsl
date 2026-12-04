cbuffer buf : register(b0)
{
    row_major float4x4 _38_qt_Matrix : packoffset(c0);
    float _38_qt_Opacity : packoffset(c4);
    float _38_progress : packoffset(c4.y);
};

Texture2D<float4> toTex : register(t0);
SamplerState _toTex_sampler : register(s0);
Texture2D<float4> fromTex : register(t1);
SamplerState _fromTex_sampler : register(s1);

static float4 gl_FragCoord;
static float4 fragColor;
static float2 qt_TexCoord0;

struct SPIRV_Cross_Input
{
    float2 qt_TexCoord0 : TEXCOORD0;
    float4 gl_FragCoord : SV_Position;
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
    float2 param = floor(gl_FragCoord.xy);
    bool changed = random(param) < _38_progress;
    float4 _49;
    if (changed)
    {
        _49 = toTex.Sample(_toTex_sampler, qt_TexCoord0);
    }
    else
    {
        _49 = fromTex.Sample(_fromTex_sampler, qt_TexCoord0);
    }
    fragColor = _49 * _38_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
