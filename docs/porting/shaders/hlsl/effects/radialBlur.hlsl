cbuffer buf : register(b0)
{
    row_major float4x4 _14_qt_Matrix : packoffset(c0);
    float _14_qt_Opacity : packoffset(c4);
    float _14_time : packoffset(c4.y);
    float2 _14_size : packoffset(c4.z);
    float4 _14_values : packoffset(c5);
    float4 _14_more : packoffset(c6);
    float4 _14_color1 : packoffset(c7);
    float4 _14_color2 : packoffset(c8);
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
    float _25;
    if (_14_values.y > 0.0f)
    {
        _25 = 0.85000002384185791015625f + (0.1500000059604644775390625f * sin((_14_time * _14_values.y) * 3.0f));
    }
    else
    {
        _25 = 1.0f;
    }
    float pulse = _25;
    float samples = clamp(_14_values.z, 1.0f, 24.0f);
    float2 _step = (((qt_TexCoord0 - 0.5f.xx) * 0.5f) * pulse) / samples.xx;
    float2 uv = qt_TexCoord0;
    float4 sum = 0.0f.xxxx;
    float weight = 1.0f;
    float total = 0.0f;
    for (int i = 0; i < 24; i++)
    {
        if (float(i) >= samples)
        {
            break;
        }
        sum += (source.Sample(_source_sampler, uv) * weight);
        total += weight;
        weight *= _14_values.w;
        uv -= _step;
    }
    fragColor = lerp(source.Sample(_source_sampler, qt_TexCoord0), sum / max(total, 9.9999997473787516355514526367188e-05f).xxxx, clamp(_14_values.x, 0.0f, 1.0f).xxxx) * _14_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
