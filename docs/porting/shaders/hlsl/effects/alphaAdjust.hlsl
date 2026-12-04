cbuffer buf : register(b0)
{
    row_major float4x4 _23_qt_Matrix : packoffset(c0);
    float _23_qt_Opacity : packoffset(c4);
    float _23_time : packoffset(c4.y);
    float2 _23_size : packoffset(c4.z);
    float4 _23_values : packoffset(c5);
    float4 _23_more : packoffset(c6);
    float4 _23_color1 : packoffset(c7);
    float4 _23_color2 : packoffset(c8);
};

Texture2D<float4> source : register(t0);
SamplerState _source_sampler : register(s0);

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

void frag_main()
{
    fragColor = (source.Sample(_source_sampler, qt_TexCoord0) * clamp(_23_values.x, 0.0f, 1.0f)) * _23_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
