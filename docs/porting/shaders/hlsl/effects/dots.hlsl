cbuffer buf : register(b0)
{
    row_major float4x4 _81_qt_Matrix : packoffset(c0);
    float _81_qt_Opacity : packoffset(c4);
    float _81_time : packoffset(c4.y);
    float2 _81_size : packoffset(c4.z);
    float4 _81_values : packoffset(c5);
    float4 _81_more : packoffset(c6);
    float4 _81_color1 : packoffset(c7);
    float4 _81_color2 : packoffset(c8);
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
    return max(_81_size.y, 1.0f) / 1080.0f;
}

float4 straight(float4 c)
{
    float4 _35;
    if (c.w > 0.0f)
    {
        _35 = float4(c.xyz / c.w.xxx, c.w);
    }
    else
    {
        _35 = 0.0f.xxxx;
    }
    return _35;
}

float luma(float3 c)
{
    return dot(c, float3(0.2989999949932098388671875f, 0.58700001239776611328125f, 0.114000000059604644775390625f));
}

float4 premultiplied(float3 rgb, float a)
{
    return float4(clamp(rgb, 0.0f.xxx, 1.0f.xxx) * a, a);
}

void frag_main()
{
    float cell = max(2.0f, lerp(4.0f, 32.0f, clamp(_81_values.x, 0.0f, 1.0f)) * perPixel());
    float2 px = qt_TexCoord0 * _81_size;
    float2 centre = (floor(px / cell.xx) + 0.5f.xx) * cell;
    float4 param = source.Sample(_source_sampler, centre / _81_size);
    float4 c = straight(param);
    float3 param_1 = c.xyz;
    float radius = (sqrt(luma(param_1)) * cell) * 0.550000011920928955078125f;
    float _dot = 1.0f - smoothstep(radius - 1.0f, radius + 0.5f, length(px - centre));
    float3 param_2 = c.xyz;
    float3 ink = lerp(luma(param_2).xxx, c.xyz, clamp(_81_values.y, 0.0f, 1.0f).xxx);
    float3 param_3 = ink * _dot;
    float param_4 = c.w;
    fragColor = premultiplied(param_3, param_4) * _81_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
