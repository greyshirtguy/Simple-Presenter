cbuffer buf : register(b0)
{
    row_major float4x4 _20_qt_Matrix : packoffset(c0);
    float _20_qt_Opacity : packoffset(c4);
    float _20_time : packoffset(c4.y);
    float2 _20_size : packoffset(c4.z);
    float4 _20_values : packoffset(c5);
    float4 _20_more : packoffset(c6);
    float4 _20_color1 : packoffset(c7);
    float4 _20_color2 : packoffset(c8);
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

float aspect()
{
    float _32;
    if (_20_size.y > 0.0f)
    {
        _32 = _20_size.x / _20_size.y;
    }
    else
    {
        _32 = 1.0f;
    }
    return _32;
}

float4 inside(float2 uv)
{
    bool _48 = uv.x < 0.0f;
    bool _55;
    if (!_48)
    {
        _55 = uv.y < 0.0f;
    }
    else
    {
        _55 = _48;
    }
    bool _62;
    if (!_55)
    {
        _62 = uv.x > 1.0f;
    }
    else
    {
        _62 = _55;
    }
    bool _69;
    if (!_62)
    {
        _69 = uv.y > 1.0f;
    }
    else
    {
        _69 = _62;
    }
    float4 _71;
    if (_69)
    {
        _71 = 0.0f.xxxx;
    }
    else
    {
        _71 = source.Sample(_source_sampler, uv);
    }
    return _71;
}

void frag_main()
{
    float2 stretch = float2(aspect(), 1.0f);
    float2 off = qt_TexCoord0 - 0.5f.xx;
    float far = dot(off * stretch, off * stretch);
    float bow = _20_values.x * 0.25f;
    float2 base = 0.5f.xx + ((off * (1.0f + (bow * far))) / (1.0f + (bow * 0.5f)).xx);
    float2 fringe = (off * _20_values.y) * 0.01200000010430812835693359375f;
    float2 param = base + fringe;
    float4 red = inside(param);
    float2 param_1 = base;
    float4 green = inside(param_1);
    float2 param_2 = base - fringe;
    float4 blue = inside(param_2);
    fragColor = float4(red.x, green.y, blue.z, max(green.w, max(red.w, blue.w))) * _20_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
