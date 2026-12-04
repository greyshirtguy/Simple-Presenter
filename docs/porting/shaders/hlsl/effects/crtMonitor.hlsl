cbuffer buf : register(b0)
{
    row_major float4x4 _74_qt_Matrix : packoffset(c0);
    float _74_qt_Opacity : packoffset(c4);
    float _74_time : packoffset(c4.y);
    float2 _74_size : packoffset(c4.z);
    float4 _74_values : packoffset(c5);
    float4 _74_more : packoffset(c6);
    float4 _74_color1 : packoffset(c7);
    float4 _74_color2 : packoffset(c8);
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

float mod(float x, float y)
{
    return x - y * floor(x / y);
}

float2 mod(float2 x, float2 y)
{
    return x - y * floor(x / y);
}

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x / y);
}

float4 mod(float4 x, float4 y)
{
    return x - y * floor(x / y);
}

float4 inside(float2 uv)
{
    bool _89 = uv.x < 0.0f;
    bool _96;
    if (!_89)
    {
        _96 = uv.y < 0.0f;
    }
    else
    {
        _96 = _89;
    }
    bool _103;
    if (!_96)
    {
        _103 = uv.x > 1.0f;
    }
    else
    {
        _103 = _96;
    }
    bool _110;
    if (!_103)
    {
        _110 = uv.y > 1.0f;
    }
    else
    {
        _110 = _103;
    }
    float4 _111;
    if (_110)
    {
        _111 = 0.0f.xxxx;
    }
    else
    {
        _111 = source.Sample(_source_sampler, uv);
    }
    return _111;
}

float4 straight(float4 c)
{
    float4 _37;
    if (c.w > 0.0f)
    {
        _37 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _37 = 0.0f.xxxx;
    }
    return _37;
}

float perPixel()
{
    return max(_74_size.y, 1.0f) / 1080.0f;
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float2 centred = (qt_TexCoord0 * 2.0f) - 1.0f.xx;
    centred *= (1.0f + (0.039999999105930328369140625f * dot(centred.yx, centred.yx)));
    float2 uv = (centred * 0.5f) + 0.5f.xx;
    float2 param = uv;
    float4 param_1 = inside(param);
    float4 c = straight(param_1);
    float stripeSize = max(_74_values.y * perPixel(), 1.0f);
    float2 px = uv * _74_size;
    float stripe = mod(floor(px.x / stripeSize), 3.0f);
    float3 _179;
    if (stripe < 0.5f)
    {
        _179 = float3(1.0f, 0.25f, 0.25f);
    }
    else
    {
        bool3 _191 = (stripe < 1.5f).xxx;
        _179 = float3(_191.x ? float3(0.25f, 1.0f, 0.25f).x : float3(0.25f, 0.25f, 1.0f).x, _191.y ? float3(0.25f, 1.0f, 0.25f).y : float3(0.25f, 0.25f, 1.0f).y, _191.z ? float3(0.25f, 1.0f, 0.25f).z : float3(0.25f, 0.25f, 1.0f).z);
    }
    float3 mask = _179;
    float _line = 0.60000002384185791015625f + (0.4000000059604644775390625f * sin((px.y / stripeSize) * 3.1415927410125732421875f));
    float3 param_2 = (((c.xyz * mask) * _line) * _74_values.x) * 1.25f;
    float param_3 = c.w;
    fragColor = premultiplied(param_2, param_3) * _74_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
