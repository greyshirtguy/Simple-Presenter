cbuffer buf : register(b0)
{
    row_major float4x4 _80_qt_Matrix : packoffset(c0);
    float _80_qt_Opacity : packoffset(c4);
    float _80_time : packoffset(c4.y);
    float2 _80_size : packoffset(c4.z);
    float4 _80_values : packoffset(c5);
    float4 _80_more : packoffset(c6);
    float4 _80_color1 : packoffset(c7);
    float4 _80_color2 : packoffset(c8);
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

float hash(float2 p)
{
    return frac(sin(dot(p, float2(127.09999847412109375f, 311.70001220703125f))) * 43758.546875f);
}

float4 inside(float2 uv)
{
    bool _36 = uv.x < 0.0f;
    bool _44;
    if (!_36)
    {
        _44 = uv.y < 0.0f;
    }
    else
    {
        _44 = _36;
    }
    bool _52;
    if (!_44)
    {
        _52 = uv.x > 1.0f;
    }
    else
    {
        _52 = _44;
    }
    bool _59;
    if (!_52)
    {
        _59 = uv.y > 1.0f;
    }
    else
    {
        _59 = _52;
    }
    float4 _61;
    if (_59)
    {
        _61 = 0.0f.xxxx;
    }
    else
    {
        _61 = source.Sample(_source_sampler, uv);
    }
    return _61;
}

void frag_main()
{
    float jolt = floor(_80_time * (2.0f + (_80_values.x * 28.0f)));
    float2 param = float2(jolt, 1.2999999523162841796875f);
    float2 param_1 = float2(jolt, 7.900000095367431640625f);
    float2 off = ((float2(hash(param), hash(param_1)) - 0.5f.xx) * _80_values.y) * 0.0599999986588954925537109375f;
    float2 param_2 = qt_TexCoord0 + off;
    fragColor = inside(param_2) * _80_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
