cbuffer buf : register(b0)
{
    row_major float4x4 _14_qt_Matrix : packoffset(c0);
    float _14_qt_Opacity : packoffset(c4);
    float _14_progress : packoffset(c4.y);
    float2 _14_resolution : packoffset(c4.z);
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
    float2 size = _14_resolution;
    float squares = lerp(1.0f, size.x / 8.0f, 1.0f - abs((2.0f * _14_progress) - 1.0f));
    float2 middle = floor(size / 2.0f.xx);
    float2 pixel = qt_TexCoord0 * size;
    float2 uv = (middle + ((floor((pixel - middle) / squares.xx) + 0.5f.xx) * squares)) / size;
    fragColor = lerp(fromTex.Sample(_fromTex_sampler, uv), toTex.Sample(_toTex_sampler, uv), _14_progress.xxxx) * _14_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
