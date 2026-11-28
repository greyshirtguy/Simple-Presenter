#include "capturescreen.h"

#include "capture.h"
#include "captureencoder.h"
#include "sessionlog.h"

#include <QGuiApplication>
#include <QOpenGLContext>
#include <QOpenGLExtraFunctions>
#include <QOpenGLFramebufferObject>
#include <QQuickGraphicsDevice>
#include <QQuickRenderControl>
#include <QQuickRenderTarget>
#include <QQuickWindow>

#include <chrono>
#include <cmath>
#include <cstring>

namespace {

// The computer's steady clock, as the encoder reads it (Engine::beganAt)
qint64 nowNs()
{
    return std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}

}

CaptureScreen::CaptureScreen(QObject *parent)
    : QObject(parent)
{
    m_timer.setSingleShot(true);
    m_timer.setTimerType(Qt::PreciseTimer);
    connect(&m_timer, &QTimer::timeout, this, &CaptureScreen::tick);
}

CaptureScreen::~CaptureScreen()
{
    stop();
    // The scene goes first, while the window it is in is still there (see NdiScreen).
    delete m_scene.data();
    releaseDrawing();
}

void CaptureScreen::setWidth(int width)
{
    if (m_size.width() == width || width < 4)
        return;
    m_size.setWidth(width);
    fit();
    emit sizeChanged();
    settle();
}

void CaptureScreen::setHeight(int height)
{
    if (m_size.height() == height || height < 2)
        return;
    m_size.setHeight(height);
    fit();
    emit sizeChanged();
    settle();
}

void CaptureScreen::fit()
{
    if (m_window) {
        m_window->setGeometry(0, 0, packed().width(), packed().height());
        m_window->contentItem()->setSize(packed());
    }
    if (m_scene)
        m_scene->setSize(packed());
}

void CaptureScreen::setActive(bool active)
{
    if (m_active == active)
        return;
    m_active = active;
    emit activeChanged();
    settle();
}

void CaptureScreen::setScene(QQuickItem *scene)
{
    if (m_scene == scene)
        return;
    m_scene = scene;
    if (m_scene && prepareDrawing()) {
        m_scene->setParentItem(m_window->contentItem());
        m_scene->setPosition({0, 0});
        m_scene->setSize(packed());
    }
    emit sceneChanged();
    settle();
}

void CaptureScreen::fail(const QString &why)
{
    stop();
    if (Capture *capture = Capture::existing())
        capture->screenFailed(why);
}

void CaptureScreen::settle()
{
    const bool wanted = m_active && m_scene;
    // (Stopped and started again for another size: what it draws into is made for one)
    if (m_running && (!wanted || (m_target && m_target->size() != packed())))
        stop();
    if (wanted && !m_running)
        start();
}

// The window nobody sees, and what draws it: as NdiScreen::prepareDrawing, which says
// why each step is as it is.
bool CaptureScreen::prepareDrawing()
{
    if (m_window)
        return true;
    if (QQuickWindow::sceneGraphBackend() == QLatin1String("software") || QGuiApplication::platformName() == QLatin1String("offscreen")) {
        fail(QStringLiteral("the app is drawing without the graphics card, and a screen cannot be drawn for a capture that way"));
        return false;
    }
    m_control = new QQuickRenderControl(this);
    m_window = new QQuickWindow(m_control);
    m_window->setColor(Qt::black);
    m_context = new QOpenGLContext(this);
    m_context->setFormat(QSurfaceFormat::defaultFormat());
    if (QOpenGLContext *shared = QOpenGLContext::globalShareContext())
        m_context->setShareContext(shared);
    if (!m_context->create()) {
        releaseDrawing();
        fail(QStringLiteral("the graphics card would not give the app somewhere to draw it (no OpenGL context)"));
        return false;
    }
    m_window->setSurfaceType(QSurface::OpenGLSurface);
    m_window->setFormat(m_context->format());
    m_window->setGeometry(0, 0, packed().width(), packed().height());
    m_window->create();
    m_surface = m_window;
    if (!m_context->makeCurrent(m_surface)) {
        releaseDrawing();
        fail(QStringLiteral("the graphics card would not let the app draw out of sight"));
        return false;
    }
    m_window->setGraphicsDevice(QQuickGraphicsDevice::fromOpenGLContext(m_context));
    connect(m_control, &QQuickRenderControl::renderRequested, this, [this] { m_changed = true; });
    connect(m_control, &QQuickRenderControl::sceneChanged, this, [this] { m_changed = true; });
    return true;
}

void CaptureScreen::releaseDrawing()
{
    if (m_context && m_surface && m_context->isValid())
        m_context->makeCurrent(m_surface);
    delete m_target;
    m_target = nullptr;
    if (m_scene && m_window && m_scene->parentItem() == m_window->contentItem())
        m_scene->setParentItem(nullptr);
    // The window goes before what was made to draw it, as Qt asks.
    delete m_window;
    m_window = nullptr;
    delete m_control;
    m_control = nullptr;
    if (m_context)
        m_context->doneCurrent();
    m_surface = nullptr;
    delete m_context;
    m_context = nullptr;
    m_initialised = false;
}

bool CaptureScreen::start()
{
    if (!prepareDrawing())
        return false;
    if (QQuickWindow::graphicsApi() != QSGRendererInterface::OpenGL && QQuickWindow::graphicsApi() != QSGRendererInterface::Unknown) {
        fail(QStringLiteral("the app is drawing with something other than OpenGL, which is what a screen is drawn for a capture with"));
        return false;
    }
    if (m_size.width() % 4 != 0 || m_size.height() % 2 != 0) {
        fail(QStringLiteral("a picture of %1 x %2 cannot be captured: its width must be a multiple of four and its height of two").arg(m_size.width()).arg(m_size.height()));
        return false;
    }
    if (!m_context->makeCurrent(m_surface)) {
        fail(QStringLiteral("the graphics card would not let the app draw it"));
        return false;
    }
    if (!m_initialised) {
        if (!m_control->initialize()) {
            fail(QStringLiteral("the app's drawing could not be started for it"));
            return false;
        }
        m_initialised = true;
    }
    // (The window is told to let go of the picture it was drawing into before that goes:
    // see NdiScreen::start.)
    m_window->setRenderTarget(QQuickRenderTarget());
    delete m_target;
    m_target = new QOpenGLFramebufferObject(packed(), QOpenGLFramebufferObject::CombinedDepthStencil);
    if (!m_target->isValid()) {
        fail(QStringLiteral("the graphics card has no room for a picture of %1 x %2").arg(m_size.width()).arg(m_size.height()));
        return false;
    }
    QQuickRenderTarget target = QQuickRenderTarget::fromOpenGLTexture(m_target->texture(), packed());
    // Drawn upside down, as the graphics card counts rows, so that read back its first
    // row is the picture's top one.
    target.setMirrorVertically(true);
    m_window->setRenderTarget(target);
    fit();
    if (m_scene)
        m_scene->setParentItem(m_window->contentItem());

    // The graphics card's own buffers to read back into, where it has such things
    m_late = m_context->format().majorVersion() >= 3;
    if (m_late) {
        QOpenGLExtraFunctions *gl = m_context->extraFunctions();
        gl->glGenBuffers(2, m_buffers);
        for (const unsigned buffer : m_buffers) {
            gl->glBindBuffer(GL_PIXEL_PACK_BUFFER, buffer);
            gl->glBufferData(GL_PIXEL_PACK_BUFFER, qopengl_GLsizeiptr(captureencoder::pictureBytes(m_size.width(), m_size.height())), nullptr, GL_STREAM_READ);
        }
        gl->glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
    }
    m_waiting = -1;
    m_changed = true;
    m_drawnOnce = false;
    m_frame = 0;
    m_beganAt = -1;
    m_drawn = 0;
    m_repeated = 0;
    m_spent = 0;
    m_most = 0;
    m_running = true;
    m_timer.start(0);
    return true;
}

void CaptureScreen::stop()
{
    m_timer.stop();
    if (!m_running)
        return;
    m_running = false;
    m_waiting = -1;
    if (m_drawn > 0) {
        SessionLog::write("capture", QStringLiteral("the screen was drawn for the capture %1 times, and at %2 frames was as it had been; drawing one and taking it back "
                                                    "from the graphics card took the app's thread %3 ms on average, %4 at most (%5)")
                                         .arg(m_drawn).arg(m_repeated).arg(m_spent / 1e6 / m_drawn, 0, 'f', 1).arg(m_most / 1e6, 0, 'f', 1)
                                         .arg(m_late ? QStringLiteral("taken back a frame late, without waiting") : QStringLiteral("taken back at once")));
    }
    if (m_late && m_context && m_surface && m_context->makeCurrent(m_surface)) {
        m_context->extraFunctions()->glDeleteBuffers(2, m_buffers);
        m_buffers[0] = m_buffers[1] = 0;
    }
    emit countsChanged();
}

QImage CaptureScreen::picture() const
{
    const int width = m_size.width();
    const int height = m_size.height();
    if (m_last.size() != captureencoder::pictureBytes(width, height))
        return QImage();
    // The colours put back together as a player would (shaders/capture.frag has them
    // taken apart)
    QImage image(width, height, QImage::Format_RGB32);
    const uchar *bright = m_last.data();
    const uchar *colour = m_last.data() + size_t(width) * height;
    for (int y = 0; y < height; ++y) {
        auto *row = reinterpret_cast<QRgb *>(image.scanLine(y));
        for (int x = 0; x < width; ++x) {
            const double luma = (bright[size_t(y) * width + x] - 16) * (255.0 / 219);
            const double blue = (colour[size_t(y / 2) * width + (x / 2) * 2] - 128) * (255.0 / 224);
            const double red = (colour[size_t(y / 2) * width + (x / 2) * 2 + 1] - 128) * (255.0 / 224);
            row[x] = qRgb(qBound(0, int(std::lround(luma + 1.5748 * red)), 255), qBound(0, int(std::lround(luma - 0.1873 * blue - 0.4681 * red)), 255),
                          qBound(0, int(std::lround(luma + 1.8556 * blue)), 255));
        }
    }
    return image;
}

// Takes the picture that was asked for a frame ago out of the graphics card's buffer and
// hands it to the encoder.
void CaptureScreen::collect()
{
    captureencoder::Engine *engine = Capture::existing() ? Capture::existing()->engine() : nullptr;
    if (m_waiting < 0 || !engine || !m_context->makeCurrent(m_surface)) {
        m_waiting = -1;
        return;
    }
    QOpenGLExtraFunctions *gl = m_context->extraFunctions();
    const size_t bytes = captureencoder::pictureBytes(m_size.width(), m_size.height());
    gl->glBindBuffer(GL_PIXEL_PACK_BUFFER, m_buffers[m_buffer]);
    if (const void *read = gl->glMapBufferRange(GL_PIXEL_PACK_BUFFER, 0, qopengl_GLsizeiptr(bytes), GL_MAP_READ_BIT)) {
        std::vector<uchar> picture = engine->take();
        std::memcpy(picture.data(), read, bytes);
        gl->glUnmapBuffer(GL_PIXEL_PACK_BUFFER);
        if (m_keeping)
            m_last = picture;
        engine->push(std::move(picture), m_waiting);
    }
    gl->glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
    m_waiting = -1;
}

// Draws the scene and asks for the picture back: into the graphics card's buffer that
// was not the last one used, to be taken out at the next frame; or, where there are no
// such buffers, at once.
bool CaptureScreen::draw()
{
    captureencoder::Engine *engine = Capture::existing() ? Capture::existing()->engine() : nullptr;
    if (!engine || !m_context->makeCurrent(m_surface))
        return false;
    m_control->polishItems();
    m_control->beginFrame();
    m_control->sync();
    m_control->render();
    m_control->endFrame();
    m_changed = false;
    m_drawnOnce = true;

    QOpenGLExtraFunctions *gl = m_context->extraFunctions();
    const QSize size = packed();
    gl->glBindFramebuffer(GL_FRAMEBUFFER, m_target->handle());
    gl->glPixelStorei(GL_PACK_ALIGNMENT, 4);
    if (m_late) {
        m_buffer = 1 - m_buffer;
        gl->glBindBuffer(GL_PIXEL_PACK_BUFFER, m_buffers[m_buffer]);
        gl->glReadPixels(0, 0, size.width(), size.height(), GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        gl->glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
        m_waiting = m_frame;
    } else {
        std::vector<uchar> picture = engine->take();
        gl->glReadPixels(0, 0, size.width(), size.height(), GL_RGBA, GL_UNSIGNED_BYTE, picture.data());
        if (m_keeping)
            m_last = picture;
        engine->push(std::move(picture), m_frame);
    }
    gl->glBindFramebuffer(GL_FRAMEBUFFER, 0);
    return true;
}

void CaptureScreen::tick()
{
    if (!m_running)
        return;
    captureencoder::Engine *engine = Capture::existing() ? Capture::existing()->engine() : nullptr;
    const qint64 began = engine ? engine->beganAt() : -1;
    if (began < 0) {
        // The encoder is not running yet (or no longer): looked at again in a moment
        m_timer.start(5);
        return;
    }
    const double period = 1e9 * qMax(1, m_rateDenominator) / qMax(1, m_rateNumerator);
    qint64 now = nowNs();
    if (began != m_beganAt) {
        m_beganAt = began;
        m_frame = qMax<qint64>(0, qint64(std::ceil((now - began) / period)));
        m_waiting = -1;
    } else if (now - (began + m_frame * period) > 4 * period) {
        // Missed by so much (the app was held up) that the frames between are left out:
        // the picture before them is held for as long
        m_frame = qint64((now - began) / period);
    }

    // The picture asked for a frame ago, and then this frame's: drawn, if the scene has
    // changed, or said to be the same
    const bool collecting = m_waiting >= 0;
    if (collecting)
        collect();
    if (m_changed || !m_drawnOnce) {
        if (!draw()) {
            fail(QStringLiteral("the graphics card stopped letting the app draw it"));
            return;
        }
        ++m_drawn;
        const qint64 took = nowNs() - now;
        m_spent += took;
        m_most = qMax(m_most, took);
    } else {
        engine->repeat(m_frame);
        ++m_repeated;
    }
    if ((m_drawn + m_repeated) % 30 == 0)
        emit countsChanged();

    ++m_frame;
    now = nowNs();
    const qint64 wait = qMax<qint64>(0, began + qint64(m_frame * period) - now);
    m_timer.start(int(wait / 1'000'000));
}
