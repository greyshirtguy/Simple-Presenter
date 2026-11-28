#pragma once

#include <QImage>
#include <QObject>
#include <QPointer>
#include <QQuickItem>
#include <QSize>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

#include <vector>

class QOpenGLContext;
class QOpenGLFramebufferObject;
class QQuickRenderControl;
class QQuickWindow;
class QSurface;

// The screen a capture is of, drawn for the capture: what NdiScreen is to NDI (ndi.h has
// how a scene is drawn out of sight, which is done the same way here), handing each
// picture to the capture's encoder (Capture, captureencoder.h) instead of to NDI.
//
// Two things are done differently, both to cost less on a small computer:
//
//   - The picture is turned into what the encoder takes on the graphics card, before it
//     is read back. An encoder wants brightness and colour apart, the colour at half the
//     size each way (NV12), which is three-eighths the bytes of red, green, blue and
//     alpha: so what is drawn into the picture that is read back is not the scene but
//     the scene put through a shader (shaders/capture.frag, in qml/CapturePicture.qml),
//     which writes those bytes four to a pixel into a picture a quarter as wide and half
//     as tall again. Read back, that is the encoder's picture as it stands. Turning a
//     1920 by 1080 picture's colours on the processor took six or seven thousandths of a
//     second on the laptop this is made on, which at sixty a second is the best part of
//     half a processor; and reading back 3 MB a picture is quicker than reading 8.
//   - The picture is read back a frame late, without waiting. Asked for a picture, the
//     graphics card has to finish drawing it first, and a plain read waits while it does
//     (as NdiScreen's does). Here the picture is asked for into a buffer of the graphics
//     card's own (a "pixel buffer object"), which comes straight back, and is taken out
//     of it at the next frame, by when it is there. Where the graphics has no such thing
//     (OpenGL before version 3), it is read the plain way.
//
// A frame is counted from the moment the encoder started (Engine::beganAt), so that the
// encoder, which counts the sound from the same moment, keeps the two together. Each
// frame's picture is stamped with the frame it was drawn at, though it is handed over a
// frame later; and for a frame at which the scene had not changed, the encoder is told
// only that, and nothing is drawn or read.
//
// The scene it is given is the whole of what is drawn: in QML,
//
//     CaptureScreen { width: Capture.width; height: Capture.height; … CapturePicture { OutputScene { … } } }
class CaptureScreen : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    // The size of the picture captured, in pixels (what is drawn into is a quarter as
    // wide and half as tall again: see above), and its frames a second as two whole
    // numbers
    Q_PROPERTY(int width READ width WRITE setWidth NOTIFY sizeChanged)
    Q_PROPERTY(int height READ height WRITE setHeight NOTIFY sizeChanged)
    Q_PROPERTY(int rateNumerator MEMBER m_rateNumerator NOTIFY rateChanged)
    Q_PROPERTY(int rateDenominator MEMBER m_rateDenominator NOTIFY rateChanged)
    // Whether it is to be drawn at all
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    // What is drawn: a CapturePicture, which is made to fill it
    Q_PROPERTY(QQuickItem *scene READ scene WRITE setScene NOTIFY sceneChanged)
    Q_CLASSINFO("DefaultProperty", "scene")
    // How many pictures have been drawn and read back, and how many frames have been
    // said to be the same as the last (for the tests)
    Q_PROPERTY(int drawn READ drawn NOTIFY countsChanged)
    Q_PROPERTY(int repeated READ repeated NOTIFY countsChanged)
    // Whether a copy of each picture handed over is kept, for picture() (the tests set
    // it: nothing is copied for nothing otherwise)
    Q_PROPERTY(bool keeping MEMBER m_keeping)

public:
    explicit CaptureScreen(QObject *parent = nullptr);
    ~CaptureScreen() override;

    int width() const { return m_size.width(); }
    void setWidth(int width);
    int height() const { return m_size.height(); }
    void setHeight(int height);
    bool active() const { return m_active; }
    void setActive(bool active);
    QQuickItem *scene() const { return m_scene; }
    void setScene(QQuickItem *scene);
    int drawn() const { return m_drawn; }
    int repeated() const { return m_repeated; }
    // The picture last handed to the encoder, its colours put back together; a null
    // image before there is one. (For the tests, which look at what goes out.)
    Q_INVOKABLE QImage picture() const;

signals:
    void sizeChanged();
    void rateChanged();
    void activeChanged();
    void sceneChanged();
    void countsChanged();

private:
    void settle();
    bool start();
    void stop();
    bool prepareDrawing();
    void releaseDrawing();
    void fit();
    void tick();
    bool draw();
    void collect();
    void fail(const QString &why);
    // The size of what is drawn into: the picture as the encoder's bytes, four to a pixel
    QSize packed() const { return {m_size.width() / 4, m_size.height() * 3 / 2}; }

    QSize m_size {1920, 1080};
    int m_rateNumerator = 30;
    int m_rateDenominator = 1;
    bool m_active = false;
    bool m_running = false;
    QPointer<QQuickItem> m_scene;

    // The drawing (as NdiScreen's)
    QQuickRenderControl *m_control = nullptr;
    QQuickWindow *m_window = nullptr;
    QOpenGLContext *m_context = nullptr;
    QSurface *m_surface = nullptr;
    QOpenGLFramebufferObject *m_target = nullptr;
    bool m_initialised = false;
    bool m_changed = true;
    bool m_drawnOnce = false;

    // The reading back: two of the graphics card's buffers taking turns, the one a
    // picture was last asked into, and the frame that picture was drawn at (less than 0
    // for none waiting)
    unsigned m_buffers[2] = {0, 0};
    int m_buffer = 0;
    bool m_late = false;
    qint64 m_waiting = -1;
    bool m_keeping = false;
    std::vector<uchar> m_last;

    QTimer m_timer;
    // The frame the next tick is for, and the encoder's start it is counted from
    qint64 m_frame = 0;
    qint64 m_beganAt = -1;
    int m_drawn = 0;
    int m_repeated = 0;
    // How long the frames that were drawn took on the app's own thread (drawing, asking
    // for the picture back and taking the last one out), in all and at most, in
    // billionths of a second: for the log, when it stops
    qint64 m_spent = 0;
    qint64 m_most = 0;
};
