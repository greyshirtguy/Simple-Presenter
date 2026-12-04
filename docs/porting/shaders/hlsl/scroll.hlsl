cbuffer buf : register(b0)
{
    row_major float4x4 _13_qt_Matrix : packoffset(c0);
    float _13_qt_Opacity : packoffset(c4);
    float _13_across : packoffset(c4.y);
    float _13_backwards : packoffset(c4.z);
    float _13_repeating : packoffset(c4.w);
    float _13_room : packoffset(c5);
    float _13_words : packoffset(c5.y);
    float _13_cycle : packoffset(c5.z);
    float _13_begin : packoffset(c5.w);
    float _13_travelled : packoffset(c6);
    float _13_bleed : packoffset(c6.y);
    float _13_span : packoffset(c6.z);
    float _13_spanTexture : packoffset(c6.w);
    float _13_fadeStart : packoffset(c7);
    float _13_fadeEnd : packoffset(c7.y);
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
    float _22;
    if (_13_across > 0.5f)
    {
        _22 = qt_TexCoord0.x;
    }
    else
    {
        _22 = qt_TexCoord0.y;
    }
    float along = _22;
    float _42;
    if (_13_across > 0.5f)
    {
        _42 = qt_TexCoord0.y;
    }
    else
    {
        _42 = qt_TexCoord0.x;
    }
    float athwart = _42;
    float _56;
    if (_13_backwards > 0.5f)
    {
        _56 = 1.0f - along;
    }
    else
    {
        _56 = along;
    }
    float c = _56 * _13_room;
    float u = (c - _13_begin) + _13_travelled;
    float _84;
    if (_13_repeating > 0.5f)
    {
        _84 = floor((u + _13_bleed) / _13_cycle);
    }
    else
    {
        _84 = 0.0f;
    }
    float i = _84;
    float local = u - (i * _13_cycle);
    bool _109 = i >= 0.0f;
    bool _117;
    if (_109)
    {
        _117 = local > (-_13_bleed);
    }
    else
    {
        _117 = _109;
    }
    bool _128;
    if (_117)
    {
        _128 = local < (_13_words + _13_bleed);
    }
    else
    {
        _128 = _117;
    }
    float shown = float(_128);
    if (_13_backwards > 0.5f)
    {
        local = _13_words - local;
    }
    float s = (local + _13_bleed) / (_13_words + (2.0f * _13_bleed));
    float t = ((athwart * _13_span) + ((_13_spanTexture - _13_span) * 0.5f)) / _13_spanTexture;
    float2 _174;
    if (_13_across > 0.5f)
    {
        _174 = float2(s, t);
    }
    else
    {
        _174 = float2(t, s);
    }
    float2 at = _174;
    float feather = smoothstep(0.0f, max(_13_fadeStart, 9.9999997473787516355514526367188e-05f), along) * smoothstep(0.0f, max(_13_fadeEnd, 9.9999997473787516355514526367188e-05f), 1.0f - along);
    fragColor = ((source.Sample(_source_sampler, clamp(at, 0.0f.xx, 1.0f.xx)) * shown) * feather) * _13_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
