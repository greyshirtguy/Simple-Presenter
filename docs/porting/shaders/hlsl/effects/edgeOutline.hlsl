cbuffer buf : register(b0)
{
    row_major float4x4 _92_qt_Matrix : packoffset(c0);
    float _92_qt_Opacity : packoffset(c4);
    float _92_time : packoffset(c4.y);
    float2 _92_size : packoffset(c4.z);
    float4 _92_values : packoffset(c5);
    float4 _92_more : packoffset(c6);
    float4 _92_color1 : packoffset(c7);
    float4 _92_color2 : packoffset(c8);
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

float4 straight(float4 c)
{
    float4 _38;
    if (c.w > 0.0f)
    {
        _38 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _38 = 0.0f.xxxx;
    }
    return _38;
}

float luma(float3 c)
{
    return dot(c, float3(0.2989999949932098388671875f, 0.58700001239776611328125f, 0.114000000059604644775390625f));
}

float at(float2 offset)
{
    float3 param = source.Sample(_source_sampler, qt_TexCoord0 + (offset / _92_size)).xyz;
    return luma(param);
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float4 param = source.Sample(_source_sampler, qt_TexCoord0);
    float4 c = straight(param);
    float2 param_1 = (-1.0f).xx;
    float tl = at(param_1);
    float2 param_2 = float2(0.0f, -1.0f);
    float t = at(param_2);
    float2 param_3 = float2(1.0f, -1.0f);
    float tr = at(param_3);
    float2 param_4 = float2(-1.0f, 0.0f);
    float l = at(param_4);
    float2 param_5 = float2(1.0f, 0.0f);
    float r = at(param_5);
    float2 param_6 = float2(-1.0f, 1.0f);
    float bl = at(param_6);
    float2 param_7 = float2(0.0f, 1.0f);
    float b = at(param_7);
    float2 param_8 = 1.0f.xx;
    float br = at(param_8);
    float gx = ((((tr + (2.0f * r)) + br) - tl) - (2.0f * l)) - bl;
    float gy = ((((bl + (2.0f * b)) + br) - tl) - (2.0f * t)) - tr;
    float edge = clamp(length(float2(gx, gy)) * 1.5f, 0.0f, 1.0f);
    float3 _line = lerp(1.0f.xxx, c.xyz, clamp(_92_values.y, 0.0f, 1.0f).xxx) * edge;
    float3 param_9 = lerp(c.xyz, _line, clamp(_92_values.x, 0.0f, 1.0f).xxx);
    float param_10 = c.w;
    fragColor = premultiplied(param_9, param_10) * _92_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
