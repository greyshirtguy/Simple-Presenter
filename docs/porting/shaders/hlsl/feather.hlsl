cbuffer buf : register(b0)
{
    row_major float4x4 _14_qt_Matrix : packoffset(c0);
    float _14_qt_Opacity : packoffset(c4);
    float _14_kind : packoffset(c4.y);
    float _14_corner : packoffset(c4.z);
    float _14_feather : packoffset(c4.w);
    float2 _14_extent : packoffset(c5);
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
    float2 halfExtent = _14_extent * 0.5f;
    float2 place = (qt_TexCoord0 - 0.5f.xx) * _14_extent;
    float inside;
    if (_14_kind > 1.5f)
    {
        inside = (1.0f - length(place / halfExtent)) * min(halfExtent.x, halfExtent.y);
    }
    else
    {
        float _62;
        if (_14_kind > 0.5f)
        {
            _62 = _14_corner;
        }
        else
        {
            _62 = 0.0f;
        }
        float radius = _62;
        float2 beyond = (abs(place) - halfExtent) + radius.xx;
        inside = (radius - length(max(beyond, 0.0f.xx))) - min(max(beyond.x, beyond.y), 0.0f);
    }
    fragColor = (source.Sample(_source_sampler, qt_TexCoord0) * smoothstep(0.0f, max(_14_feather, 0.001000000047497451305389404296875f), inside)) * _14_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
