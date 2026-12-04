cbuffer buf : register(b0)
{
    row_major float4x4 _15_qt_Matrix : packoffset(c0);
    float _15_qt_Opacity : packoffset(c4);
    float _15_time : packoffset(c4.y);
    float2 _15_size : packoffset(c4.z);
    float4 _15_values : packoffset(c5);
    float4 _15_more : packoffset(c6);
    float4 _15_color1 : packoffset(c7);
    float4 _15_color2 : packoffset(c8);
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

float perPixel()
{
    return max(_15_size.y, 1.0f) / 1080.0f;
}

void frag_main()
{
    float out_ = length(qt_TexCoord0 - 0.5f.xx) * 2.0f;
    float edge = clamp((out_ - (1.0f - _15_values.y)) / 0.60000002384185791015625f, 0.0f, 1.0f);
    float reach = ((_15_values.x * 24.0f) * perPixel()) * edge;
    float4 sum = 0.0f.xxxx;
    for (int i = 0; i < 16; i++)
    {
        float angle = float(i) * 2.3999631404876708984375f;
        float r = reach * sqrt((float(i) + 0.5f) / 16.0f);
        sum += source.Sample(_source_sampler, qt_TexCoord0 + ((float2(cos(angle), sin(angle)) * r) / _15_size));
    }
    fragColor = (sum / 16.0f.xxxx) * _15_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
