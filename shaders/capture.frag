#version 440

// Not a transition: what turns a screen's picture into the bytes a video encoder takes,
// on the graphics card, for a capture (src/capturescreen.h says why, and
// qml/CapturePicture.qml draws with it).
//
// `source` is the screen as it is drawn, `size` pixels. What is drawn here is a picture a
// quarter as wide and half as tall again, each of whose pixels is four bytes of the
// encoder's picture (NV12), so that read back a row after another it is that picture:
//
//   - its first `size.y` rows are the brightness of the screen's pixels, four to a pixel;
//   - the rows after are the colour, at half the size each way: for every two-by-two
//     block of the screen's pixels, the two colour values of their average, two blocks
//     to a pixel.
//
// The colours are those of high-definition video (BT.709), in the range video keeps to:
// brightness from 16 to 235 of 255, colour from 16 to 240 about 128. The encoder says so
// in what it makes (captureencoder.cpp), and a player turns them back.
//
// It is drawn with no blending, since the fourth byte of each pixel is as much a part of
// the picture as the other three.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // The size of the screen's picture, in pixels
    vec2 size;
};

layout(binding = 1) uniform sampler2D source;

// The screen's pixel at a column and a row, counted from its top left
vec3 pixel(float column, float row)
{
    return texture(source, vec2((column + 0.5) / size.x, (row + 0.5) / size.y)).rgb;
}

float brightness(vec3 colour)
{
    return 16.0 / 255.0 + dot(colour, vec3(0.2126, 0.7152, 0.0722)) * (219.0 / 255.0);
}

// The two colour values of the average of a two-by-two block whose top left pixel is at a
// column and a row
vec2 colourOf(float column, float row)
{
    vec3 colour = (pixel(column, row) + pixel(column + 1.0, row) + pixel(column, row + 1.0) + pixel(column + 1.0, row + 1.0)) * 0.25;
    return vec2(128.0 / 255.0 + dot(colour, vec3(-0.114572, -0.385428, 0.5)) * (224.0 / 255.0),
                128.0 / 255.0 + dot(colour, vec3(0.5, -0.454153, -0.045847)) * (224.0 / 255.0));
}

void main()
{
    // Which of this picture's pixels is being drawn
    float column = floor(qt_TexCoord0.x * size.x * 0.25);
    float row = floor(qt_TexCoord0.y * size.y * 1.5);
    float first = column * 4.0;
    if (row < size.y) {
        fragColor = vec4(brightness(pixel(first, row)), brightness(pixel(first + 1.0, row)), brightness(pixel(first + 2.0, row)),
                         brightness(pixel(first + 3.0, row)));
    } else {
        float top = (row - size.y) * 2.0;
        fragColor = vec4(colourOf(first, top), colourOf(first + 2.0, top));
    }
}
