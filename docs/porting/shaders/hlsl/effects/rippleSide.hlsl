cbuffer buf : register(b0)
{
    row_major float4x4 _24_qt_Matrix : packoffset(c0);
    float _24_qt_Opacity : packoffset(c4);
    float _24_time : packoffset(c4.y);
    float2 _24_size : packoffset(c4.z);
    float4 _24_values : packoffset(c5);
    float4 _24_more : packoffset(c6);
    float4 _24_color1 : packoffset(c7);
    float4 _24_color2 : packoffset(c8);
};

Texture2D<float4> source : register(t0);
SamplerState _source_sampler : register(s0);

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
    float2 uv = qt_TexCoord0;
    uv.x += (sin((uv.y * 40.0f) + ((_24_time * _24_values.x) * 6.0f)) * 0.004999999888241291046142578125f);
    uv.y += (sin((uv.x * 25.0f) + ((_24_time * _24_values.x) * 4.0f)) * 0.0030000000260770320892333984375f);
    fragColor = source.Sample(_source_sampler, uv) * _24_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
