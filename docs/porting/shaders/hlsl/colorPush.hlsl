cbuffer buf : register(b0)
{
    row_major float4x4 _77_qt_Matrix : packoffset(c0);
    float _77_qt_Opacity : packoffset(c4);
    float _77_progress : packoffset(c4.y);
};

Texture2D<float4> toTex : register(t0);
SamplerState _toTex_sampler : register(s0);
Texture2D<float4> fromTex : register(t1);
SamplerState _fromTex_sampler : register(s1);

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

float4 picture(Texture2D<float4> tex, SamplerState _tex_sampler, float2 uv)
{
    float2 pixel = max(fwidth(uv), 9.9999999747524270787835121154785e-07f.xx);
    float2 cover = clamp((uv / pixel) + 0.5f.xx, 0.0f.xx, 1.0f.xx) * clamp(((1.0f.xx - uv) / pixel) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    return tex.Sample(_tex_sampler, clamp(uv, 0.0f.xx, 1.0f.xx)) * (cover.x * cover.y);
}

float4 pushed(float2 side)
{
    float2 param = qt_TexCoord0 - (side * (1.0f - _77_progress));
    float2 param_1 = qt_TexCoord0 + (side * _77_progress);
    return picture(toTex, _toTex_sampler, param) + (picture(fromTex, _fromTex_sampler, param_1) * (1.0f - _77_progress));
}

void frag_main()
{
    float2 param = float2(1.0f, 0.0f);
    float4 red = pushed(param);
    float2 param_1 = float2(-1.0f, 0.0f);
    float4 green = pushed(param_1);
    float2 param_2 = float2(0.0f, 1.0f);
    float4 blue = pushed(param_2);
    fragColor = float4(red.x, green.y, blue.z, ((red.w + green.w) + blue.w) / 3.0f) * _77_qt_Opacity;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    qt_TexCoord0 = stage_input.qt_TexCoord0;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.fragColor = fragColor;
    return stage_output;
}
