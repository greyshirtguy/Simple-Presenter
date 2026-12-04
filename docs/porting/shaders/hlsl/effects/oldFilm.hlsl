cbuffer buf : register(b0)
{
    row_major float4x4 _89_qt_Matrix : packoffset(c0);
    float _89_qt_Opacity : packoffset(c4);
    float _89_time : packoffset(c4.y);
    float2 _89_size : packoffset(c4.z);
    float4 _89_values : packoffset(c5);
    float4 _89_more : packoffset(c6);
    float4 _89_color1 : packoffset(c7);
    float4 _89_color2 : packoffset(c8);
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

float hash(float2 p)
{
    return frac(sin(dot(p, float2(127.09999847412109375f, 311.70001220703125f))) * 43758.546875f);
}

float4 inside(float2 uv)
{
    bool _104 = uv.x < 0.0f;
    bool _111;
    if (!_104)
    {
        _111 = uv.y < 0.0f;
    }
    else
    {
        _111 = _104;
    }
    bool _118;
    if (!_111)
    {
        _118 = uv.x > 1.0f;
    }
    else
    {
        _118 = _111;
    }
    bool _125;
    if (!_118)
    {
        _125 = uv.y > 1.0f;
    }
    else
    {
        _125 = _118;
    }
    float4 _126;
    if (_125)
    {
        _126 = 0.0f.xxxx;
    }
    else
    {
        _126 = source.Sample(_source_sampler, uv);
    }
    return _126;
}

float4 straight(float4 c)
{
    float4 _41;
    if (c.w > 0.0f)
    {
        _41 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _41 = 0.0f.xxxx;
    }
    return _41;
}

float perPixel()
{
    return max(_89_size.y, 1.0f) / 1080.0f;
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float frame = floor(_89_time * (4.0f + (_89_more.x * 20.0f)));
    float2 param = float2(frame, 1.0f);
    float2 uv = qt_TexCoord0 + float2(0.0f, ((hash(param) - 0.5f) * _89_more.y) * 0.300000011920928955078125f);
    float2 param_1 = uv;
    float4 param_2 = inside(param_1);
    float4 c = straight(param_2);
    float3 brown = float3(dot(c.xyz, float3(0.39300000667572021484375f, 0.768999993801116943359375f, 0.18899999558925628662109375f)), dot(c.xyz, float3(0.3490000069141387939453125f, 0.68599998950958251953125f, 0.16799999773502349853515625f)), dot(c.xyz, float3(0.272000014781951904296875f, 0.533999979496002197265625f, 0.13099999725818634033203125f)));
    float3 rgb = lerp(c.xyz, brown, _89_values.x.xxx);
    float2 param_3 = float2(frame, 7.0f);
    rgb *= (1.0f + ((hash(param_3) - 0.5f) * 0.25f));
    float2 param_4 = (qt_TexCoord0 * _89_size) + frame.xx;
    rgb += (((hash(param_4) - 0.5f) * _89_values.y) * 0.4000000059604644775390625f).xxx;
    for (int i = 0; i < 3; i++)
    {
        float n = float(i);
        float2 param_5 = float2(frame, n + 9.0f);
        if (hash(param_5) < (_89_values.z * 0.60000002384185791015625f))
        {
            float2 param_6 = float2((frame * 0.12999999523162841796875f) + n, 3.0f);
            float x = hash(param_6);
            float across = (abs(qt_TexCoord0.x - x) * _89_size.x) / perPixel();
            rgb = lerp(rgb, 0.85000002384185791015625f.xxx, ((1.0f - smoothstep(0.0f, 1.5f, across)) * 0.699999988079071044921875f).xxx);
        }
    }
    rgb *= (1.0f - (_89_values.w * smoothstep(0.3499999940395355224609375f, 0.89999997615814208984375f, length(qt_TexCoord0 - 0.5f.xx) * 1.35000002384185791015625f)));
    float3 param_7 = rgb;
    float param_8 = c.w;
    fragColor = premultiplied(param_7, param_8) * _89_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
