#include "testhook.h"

#include "audiomixer.h"
#include "benchmark.h"
#include "capturescreen.h"
#include "decklink.h"
#include "ndi.h"
#include "proremote.h"
#include "richtext.h"
#include "textlayout.h"
#include "zipreader.h"

#include <QClipboard>
#include <QCommandLineParser>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDragEnterEvent>
#include <QFile>
#include <QGuiApplication>
#include <QColor>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QKeyEvent>
#include <QMimeData>
#include <QMouseEvent>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQuickItem>
#include <QPointer>
#include <QProcess>
#include <QQuickWindow>
#include <QThread>
#include <QVideoSink>
#include <QTcpSocket>
#include <QTextStream>
#include <QTimer>
#include <QUrl>
#include <QWheelEvent>

#include <cstdio>
#include <cstdlib>

// (Qt's own way of sending a key by way of an application's shortcuts, which it keeps
// for its tests.)
Q_GUI_EXPORT bool qt_sendShortcutOverrideEvent(QObject *o, ulong timestamp, int k, Qt::KeyboardModifiers mods, const QString &text, bool autorep, ushort count);

namespace {

// What a test script works the windows with: the mouse, the keyboard, files dragged in,
// and ways of looking at what the windows then show.
class TestInput : public QObject
{
    Q_OBJECT
public:
    QQuickWindow *window = nullptr;
    QString directory;

    // The first audience screen's window and the first stage screen's, as they are now:
    // looked for each time, since a screen's window is made again when the screen is
    // set to something else.
    static QQuickWindow *named(const char *name)
    {
        const auto all = QGuiApplication::allWindows();
        for (QWindow *candidate : all) {
            if (candidate->objectName() == QLatin1String(name))
                return qobject_cast<QQuickWindow *>(candidate);
        }
        return nullptr;
    }

    // type: 0 press, 1 move with the button down, 2 release, 3 double click, 4 move with no button
    Q_INVOKABLE void mouse(int type, qreal x, qreal y, int modifiers = 0, int button = Qt::LeftButton)
    {
        mouseOn(window, type, x, y, modifiers, button);
    }
    // The same in another of the app's windows, by its name ("calendarWindow"), at a point
    // of that window
    Q_INVOKABLE void mouseIn(const QString &name, int type, qreal x, qreal y, int modifiers = 0, int button = Qt::LeftButton)
    {
        if (QQuickWindow *other = named(name.toLatin1().constData()))
            mouseOn(other, type, x, y, modifiers, button);
    }
    void mouseOn(QQuickWindow *target, int type, qreal x, qreal y, int modifiers, int button)
    {
        const QPointF at(x, y);
        const auto send = [&](QEvent::Type kind, Qt::MouseButtons held) {
            QMouseEvent event(kind, at, target->mapToGlobal(at), kind == QEvent::MouseMove ? Qt::NoButton : Qt::MouseButton(button),
                              held, Qt::KeyboardModifiers(modifiers));
            QCoreApplication::sendEvent(target, &event);
        };
        if (type == 0)
            send(QEvent::MouseButtonPress, Qt::MouseButton(button));
        else if (type == 1)
            send(QEvent::MouseMove, Qt::MouseButton(button));
        else if (type == 2)
            send(QEvent::MouseButtonRelease, Qt::NoButton);
        else if (type == 4)
            send(QEvent::MouseMove, Qt::NoButton);
        else {
            send(QEvent::MouseButtonPress, Qt::MouseButton(button));
            send(QEvent::MouseButtonRelease, Qt::NoButton);
            send(QEvent::MouseButtonPress, Qt::MouseButton(button));
            send(QEvent::MouseButtonDblClick, Qt::MouseButton(button));
            send(QEvent::MouseButtonRelease, Qt::NoButton);
        }
    }
    // The wheel of a mouse turned at a point of the window: `angle` in eighths of a
    // degree as Qt counts it, 120 being one notch, away from the hand being positive.
    Q_INVOKABLE void wheel(qreal x, qreal y, int angle, int modifiers = 0)
    {
        const QPointF at(x, y);
        QWheelEvent event(at, window->mapToGlobal(at), QPoint(), QPoint(0, angle), Qt::NoButton, Qt::KeyboardModifiers(modifiers),
                          Qt::NoScrollPhase, false);
        QCoreApplication::sendEvent(window, &event);
    }
    // A key as the desktop would deliver it, by way of the app's shortcuts
    Q_INVOKABLE bool shortcut(int key, int modifiers = 0)
    {
        return qt_sendShortcutOverrideEvent(window, 0, key, Qt::KeyboardModifiers(modifiers), QString(), false, 1);
    }
    Q_INVOKABLE void key(int key, int modifiers = 0, const QString &text = QString())
    {
        QKeyEvent press(QEvent::KeyPress, key, Qt::KeyboardModifiers(modifiers), text);
        QCoreApplication::sendEvent(window, &press);
        QKeyEvent release(QEvent::KeyRelease, key, Qt::KeyboardModifiers(modifiers), text);
        QCoreApplication::sendEvent(window, &release);
    }
    // One half of a key press: the key going down, or coming up. `repeat` marks it as one
    // of the pairs a held key sends over and over; `scanCode` is where the key is on the
    // keyboard, as the desktop numbers it.
    Q_INVOKABLE void keyDown(int key, bool repeat = false, const QString &text = QString(), int modifiers = 0, int scanCode = 0)
    {
        QKeyEvent press(QEvent::KeyPress, key, Qt::KeyboardModifiers(modifiers), scanCode, 0, 0, text, repeat);
        QCoreApplication::sendEvent(window, &press);
    }
    Q_INVOKABLE void keyUp(int key, bool repeat = false, const QString &text = QString(), int modifiers = 0, int scanCode = 0)
    {
        QKeyEvent release(QEvent::KeyRelease, key, Qt::KeyboardModifiers(modifiers), scanCode, 0, 0, text, repeat);
        QCoreApplication::sendEvent(window, &release);
    }
    Q_INVOKABLE void type(const QString &text)
    {
        for (const QChar c : text)
            key(c == u'\n' ? Qt::Key_Return : 0, 0, c == u'\n' ? QString() : QString(c));
    }
    // The shape of the pointer over the operator window, as a Qt::CursorShape: what the window was last told to show
    Q_INVOKABLE int pointerShape() { return int(window->cursor().shape()); }
    // The window behaves as if it had the keyboard, whatever other window was shown since.
    Q_INVOKABLE void focus()
    {
        QFocusEvent focusIn(QEvent::FocusIn);
        QCoreApplication::sendEvent(window, &focusIn);
    }
    Q_INVOKABLE void grab(const QString &name) { window->grabWindow().save(directory + "/" + name + ".png"); }
    // The colour of a pixel of another of the app's windows, by its name, as "#rrggbb"
    Q_INVOKABLE QString pixelIn(const QString &window, qreal x, qreal y)
    {
        QQuickWindow *other = named(window.toLatin1().constData());
        if (!other)
            return {};
        const QImage image = other->grabWindow();
        const qreal ratio = image.width() / std::max<qreal>(1, other->width());
        return QColor(image.pixel(int(x * ratio), int(y * ratio))).name();
    }
    // How light each of some points of another of the app's windows is, from 0 to 255, the window drawn once for
    // them all: `points` are [x, y] each, as shares of the window. For watching what a second audience screen
    // shows from moment to moment (lookreveal.qml).
    Q_INVOKABLE QVariantList greysIn(const QString &window, const QVariantList &points)
    {
        QQuickWindow *other = named(window.toLatin1().constData());
        if (!other)
            return {};
        const QImage image = other->grabWindow();
        QVariantList greys;
        if (image.isNull())
            return greys;
        for (const QVariant &point : points) {
            const QVariantList at = point.toList();
            const int x = qBound(0, int(at.value(0).toDouble() * image.width()), image.width() - 1);
            const int y = qBound(0, int(at.value(1).toDouble() * image.height()), image.height() - 1);
            greys << qGray(image.pixel(x, y));
        }
        return greys;
    }
    // A picture of another of the app's windows, by its name ("calendarWindow")
    Q_INVOKABLE void grabIn(const QString &window, const QString &name)
    {
        if (QQuickWindow *other = named(window.toLatin1().constData()))
            other->grabWindow().save(directory + "/" + name + ".png");
    }
    Q_INVOKABLE void grabOutput(const QString &name)
    {
        if (QQuickWindow *output = named("output"))
            output->grabWindow().save(directory + "/" + name + ".png");
    }
    Q_INVOKABLE void grabStage(const QString &name)
    {
        if (QQuickWindow *stage = named("stage"))
            stage->grabWindow().save(directory + "/" + name + ".png");
    }
    // How much of a part of a picture is red, from 0 to 1 (see windowRed)
    static double redShare(const QImage &image, const QRect &asked)
    {
        const QRect part = asked.intersected(image.rect());
        qint64 red = 0;
        for (int row = part.top(); row <= part.bottom(); ++row) {
            const QRgb *line = reinterpret_cast<const QRgb *>(image.constScanLine(row));
            for (int column = part.left(); column <= part.right(); ++column)
                red += qRed(line[column]) > 150 && qGreen(line[column]) < 90 && qBlue(line[column]) < 90 ? 1 : 0;
        }
        return part.isEmpty() ? 0 : double(red) / (double(part.width()) * part.height());
    }
    // The colour of a pixel of the output or the stage window, as "#rrggbb"; x and y from 0 to 1
    // A pixel of the operator window, at a point of it, as "#rrggbb"
    Q_INVOKABLE QString windowPixel(qreal x, qreal y)
    {
        const QImage image = window->grabWindow();
        const qreal ratio = image.width() / qreal(window->width());
        return image.pixelColor(qBound(0, int(x * ratio), image.width() - 1), qBound(0, int(y * ratio), image.height() - 1)).name();
    }
    // How much of a part of the operator window is lighter than a grey (0 to 255), from 0 to 1; the part is
    // given in the window's own points. (One picture of the window, however big the part.)
    Q_INVOKABLE double windowLighter(qreal x, qreal y, qreal width, qreal height, int grey)
    {
        const QImage image = window->grabWindow().convertToFormat(QImage::Format_RGB32);
        const qreal ratio = image.width() / qreal(window->width());
        const QRect part = QRect(int(x * ratio), int(y * ratio), int(width * ratio), int(height * ratio)).intersected(image.rect());
        qint64 lighter = 0;
        for (int row = part.top(); row <= part.bottom(); ++row) {
            const QRgb *line = reinterpret_cast<const QRgb *>(image.constScanLine(row));
            for (int column = part.left(); column <= part.right(); ++column)
                lighter += qGray(line[column]) > grey ? 1 : 0;
        }
        return part.isEmpty() ? 0 : double(lighter) / (double(part.width()) * part.height());
    }
    // How much of a part of the operator window is red (and not orange, nor the fringe of white text), from 0 to 1:
    // for text that was given a colour, which is too fine to find a point at a time. The part is in the window's
    // own points.
    Q_INVOKABLE double windowRed(qreal x, qreal y, qreal width, qreal height)
    {
        const QImage image = window->grabWindow().convertToFormat(QImage::Format_RGB32);
        const qreal ratio = image.width() / qreal(window->width());
        return redShare(image, QRect(int(x * ratio), int(y * ratio), int(width * ratio), int(height * ratio)));
    }
    // How much of a part of a picture is within `tolerance` of a colour ("#rrggbb") in each of red, green and blue,
    // from 0 to 1 (see windowShare)
    static double colourShare(const QImage &image, const QRect &asked, const QString &colour, int tolerance)
    {
        const QRect part = asked.intersected(image.rect());
        const QColor wanted(colour);
        qint64 near = 0;
        for (int row = part.top(); row <= part.bottom(); ++row) {
            const QRgb *line = reinterpret_cast<const QRgb *>(image.constScanLine(row));
            for (int column = part.left(); column <= part.right(); ++column) {
                const QRgb at = line[column];
                near += qAbs(qRed(at) - wanted.red()) <= tolerance && qAbs(qGreen(at) - wanted.green()) <= tolerance
                        && qAbs(qBlue(at) - wanted.blue()) <= tolerance ? 1 : 0;
            }
        }
        return part.isEmpty() ? 0 : double(near) / (double(part.width()) * part.height());
    }
    // How much of a part of the operator window is near a colour, from 0 to 1: for letters filled with something,
    // which are too fine, and their shapes too much the font's, to find a point at a time. The part is in the
    // window's own points.
    Q_INVOKABLE double windowShare(qreal x, qreal y, qreal width, qreal height, const QString &colour, int tolerance)
    {
        const QImage image = window->grabWindow().convertToFormat(QImage::Format_RGB32);
        const qreal ratio = image.width() / qreal(window->width());
        return colourShare(image, QRect(int(x * ratio), int(y * ratio), int(width * ratio), int(height * ratio)), colour, tolerance);
    }
    // The same of a part of the output window, the part given as shares of the window
    Q_INVOKABLE double outputShare(qreal x, qreal y, qreal width, qreal height, const QString &colour, int tolerance)
    {
        QQuickWindow *output = named("output");
        if (!output)
            return -1;
        const QImage image = output->grabWindow().convertToFormat(QImage::Format_RGB32);
        return colourShare(image, QRect(int(x * image.width()), int(y * image.height()), int(width * image.width()),
                                        int(height * image.height())), colour, tolerance);
    }
    // The same of a part of the output or the stage window, the part given as shares of the window
    Q_INVOKABLE double red(bool ofStage, qreal x, qreal y, qreal width, qreal height)
    {
        QQuickWindow *window = named(ofStage ? "stage" : "output");
        if (!window)
            return -1;
        const QImage image = window->grabWindow().convertToFormat(QImage::Format_RGB32);
        return redShare(image, QRect(int(x * image.width()), int(y * image.height()), int(width * image.width()),
                                     int(height * image.height())));
    }
    Q_INVOKABLE QString pixel(bool ofStage, qreal x, qreal y)
    {
        QQuickWindow *window = named(ofStage ? "stage" : "output");
        if (!window)
            return QString();
        const QImage image = window->grabWindow();
        return image.pixelColor(qBound(0, int(x * image.width()), image.width() - 1),
                                qBound(0, int(y * image.height()), image.height() - 1)).name();
    }
    // How much of a part of the output or the stage window is not black, from 0 to 1
    Q_INVOKABLE double lit(bool ofStage, qreal x, qreal y, qreal width, qreal height)
    {
        QQuickWindow *window = named(ofStage ? "stage" : "output");
        if (!window)
            return -1;
        const QImage image = window->grabWindow().convertToFormat(QImage::Format_RGB32);
        const QRect part = QRect(int(x * image.width()), int(y * image.height()), int(width * image.width()),
                                 int(height * image.height())).intersected(image.rect());
        qint64 lit = 0;
        for (int row = part.top(); row <= part.bottom(); ++row) {
            const QRgb *line = reinterpret_cast<const QRgb *>(image.constScanLine(row));
            for (int column = part.left(); column <= part.right(); ++column)
                lit += qGray(line[column]) > 40 ? 1 : 0;
        }
        return part.isEmpty() ? 0 : double(lit) / (double(part.width()) * part.height());
    }
    // Keeps a copy of a file as it is now, beside the pictures
    Q_INVOKABLE bool snapshot(const QString &path, const QString &name)
    {
        const QString target = directory + "/" + name;
        QFile::remove(target);
        return QFile::copy(path, target);
    }
    // What a text is scaled by to suit a box, and how tall it stands laid out in one of that width
    Q_INVOKABLE double fitScale(const QVariant &richText, double width, double height, int fit)
    {
        return fittingScale(richText.value<RichText>(), QSizeF(width, height), fit);
    }
    Q_INVOKABLE double laidOutHeight(const QVariant &richText, double width) { return layoutText(richText.value<RichText>(), width).height; }
    Q_INVOKABLE QString readText(const QString &path)
    {
        QFile file(path);
        return file.open(QIODevice::ReadOnly) ? QString::fromUtf8(file.readAll()) : QString();
    }
    // The entries of a zip archive (a PowerPoint file Export to PowerPoint wrote), and one
    // of them as text: empty where the archive or the entry cannot be read
    Q_INVOKABLE QStringList zipEntries(const QString &path)
    {
        ZipReader reader;
        QString error;
        QStringList names;
        if (reader.open(path, &error)) {
            for (const ZipReader::Entry &entry : reader.entries())
                names << entry.name;
        }
        return names;
    }
    Q_INVOKABLE QString zipText(const QString &path, const QString &name)
    {
        ZipReader reader;
        QString error;
        if (!reader.open(path, &error))
            return {};
        for (const ZipReader::Entry &entry : reader.entries()) {
            QByteArray bytes;
            if (entry.name == name && reader.read(entry, &bytes, &error))
                return QString::fromUtf8(bytes);
        }
        return {};
    }
    Q_INVOKABLE void say(const QString &line) { QTextStream(stdout) << line << "\n"; }
    Q_INVOKABLE qint64 now() { return QDateTime::currentMSecsSinceEpoch(); }
    // A button held down for a while, as a hand holds one before it drags: the app's
    // thread waits this many milliseconds, doing nothing, so that its clocks move on with
    // nothing else happening (a press becomes a drag only after a moment: dragstart.h).
    // Called between a press and the moves of a drag, in one step of a script.
    Q_INVOKABLE void hold(int milliseconds) { QThread::msleep(qMax(0, milliseconds)); }
    // CPU time this process has used so far, in milliseconds
    Q_INVOKABLE double cpu()
    {
        QFile stat("/proc/self/stat");
        if (!stat.open(QIODevice::ReadOnly))
            return 0;
        const QList<QByteArray> fields = stat.readAll().split(' ');
        return (fields.value(13).toDouble() + fields.value(14).toDouble()) * 10;
    }
    Q_INVOKABLE bool exists(const QString &path) { return QFile::exists(path); }
    Q_INVOKABLE QString fileHash(const QString &path)
    {
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly))
            return QString();
        return QString::fromLatin1(QCryptographicHash::hash(file.readAll(), QCryptographicHash::Sha1).toHex());
    }
    Q_INVOKABLE QString plain(const QVariant &richText) const { return richText.value<RichText>().plainText(); }
    Q_INVOKABLE QVariantList runsOf(const QVariant &richText) const
    {
        QVariantList runs;
        const RichText text = richText.value<RichText>();
        for (const TextParagraph &paragraph : text.paragraphs) {
            for (const TextRun &run : paragraph.runs) {
                QVariantMap map = run.format();
                map.insert("text", run.text);
                map.insert("color", run.fill.name());
                map.insert("superscript", run.superscript);
                runs.append(map);
            }
        }
        return runs;
    }
    // How each paragraph of a RichText value is aligned, as Qt's flags (left 1, right 2, centred 4, justified 8)
    Q_INVOKABLE QVariantList alignmentsOf(const QVariant &richText) const
    {
        QVariantList alignments;
        for (const TextParagraph &paragraph : richText.value<RichText>().paragraphs)
            alignments.append(int(paragraph.alignment));
        return alignments;
    }
    // Puts words on the clipboard as another program would: as words, and, if given, as the same words with a
    // formatting of their own (HTML), so that what a paste takes of them can be seen.
    Q_INVOKABLE void setClipboard(const QString &text, const QString &html = QString())
    {
        auto *data = new QMimeData;
        data->setText(text);
        if (!html.isEmpty())
            data->setHtml(html);
        QGuiApplication::clipboard()->setMimeData(data);
    }
    Q_INVOKABLE void quit() { QCoreApplication::quit(); }
    // How many streams of sound to be played the system's sound service (PipeWire) has of this app's now, by what its
    // own pw-dump says; -1 if it cannot be asked. For seeing that a sound device the app has closed has been let go
    // of there too, which is not the same thing: see MixOutput::close in audiomixer.cpp.
    Q_INVOKABLE int soundStreams()
    {
        QProcess dump;
        dump.start(QStringLiteral("pw-dump"), QStringList());
        if (!dump.waitForFinished(5000) || dump.exitStatus() != QProcess::NormalExit || dump.exitCode() != 0)
            return -1;
        const QJsonArray objects = QJsonDocument::fromJson(dump.readAllStandardOutput()).array();
        int found = 0;
        for (const QJsonValue &each : objects) {
            const QJsonObject props = each.toObject().value(QLatin1String("info")).toObject().value(QLatin1String("props")).toObject();
            if (props.value(QLatin1String("media.class")).toString() == QLatin1String("Stream/Output/Audio")
                && props.value(QLatin1String("application.process.id")).toVariant().toLongLong() == QCoreApplication::applicationPid())
                ++found;
        }
        return found;
    }
    // The sound device let go of as it is when the app begins to quit (AudioMixer::end): nothing is heard after
    Q_INVOKABLE void endSound()
    {
        if (AudioMixer *mixer = AudioMixer::existing())
            mixer->end();
    }
    // How much of the picture an NDI screen last drew to send is red, from 0 to 1 (see redShare); -1 before there is
    // one
    Q_INVOKABLE double ndiRed(QObject *screen)
    {
        auto *sender = qobject_cast<NdiScreen *>(screen);
        const QImage picture = sender ? sender->picture().convertToFormat(QImage::Format_RGB32) : QImage();
        return picture.isNull() ? -1 : redShare(picture, picture.rect());
    }
    // A pixel of the picture a Blackmagic screen last handed its card, as "#aarrggbb", opacity and all; the place
    // as shares of the picture. "" before there is one.
    Q_INVOKABLE QString deckLinkPixel(QObject *screen, double x, double y)
    {
        auto *sender = qobject_cast<DeckLinkScreen *>(screen);
        const QImage picture = sender ? sender->picture() : QImage();
        if (picture.isNull())
            return QString();
        return picture.pixelColor(qBound(0, int(x * picture.width()), picture.width() - 1),
                                  qBound(0, int(y * picture.height()), picture.height() - 1)).name(QColor::HexArgb);
    }
    // A pixel of the picture a capture's screen last handed its encoder, as "#rrggbb", its colours put back together
    // as a player would put them; the place as shares of the picture. "" before there is one (the screen keeps a
    // copy only once it has been told to: its `keeping`).
    Q_INVOKABLE QString capturePixel(QObject *screen, double x, double y)
    {
        auto *drawn = qobject_cast<CaptureScreen *>(screen);
        const QImage picture = drawn ? drawn->picture() : QImage();
        if (picture.isNull())
            return QString();
        return picture.pixelColor(qBound(0, int(x * picture.width()), picture.width() - 1),
                                  qBound(0, int(y * picture.height()), picture.height() - 1)).name(QColor::HexRgb);
    }
    // Begins keeping how evenly `property` of `item` changes at each sync of the output (MotionTiming, in
    // benchmark.h): what each frame of the output draws of it. And what was kept, which stops keeping it: frames, and
    // uneven (frames it moved by a quarter more or less than in most) and stopped (frames it did not move in).
    Q_INVOKABLE void watchMotion(QObject *item, const QString &property)
    {
        delete motion;
        QQuickWindow *output = named("output");
        motion = output && item ? new MotionTiming(output, item, property.toUtf8(), this) : nullptr;
    }
    Q_INVOKABLE QVariantMap motionSoFar()
    {
        if (!motion)
            return {};
        const QVariantMap kept = motion->summary();
        motion->deleteLater();
        motion = nullptr;
        return kept;
    }
    QPointer<MotionTiming> motion;
    // The same for what becomes of the frames of the video playing on the output (VideoTiming, in benchmark.h): from
    // now, and what became of them, which stops keeping it: frames, others (frames of the output for anything but the
    // video), held, notShown, and the longest waits
    Q_INVOKABLE void watchVideo()
    {
        delete video;
        video = nullptr;
        QQuickWindow *output = named("output");
        QObject *sink = output ? output->property("liveVideoSink").value<QObject *>() : nullptr;
        if (auto *videoSink = qobject_cast<QVideoSink *>(sink))
            video = new VideoTiming(output, videoSink, this);
    }
    // Milliseconds since the app started, the clock VideoTiming's times are on
    Q_INVOKABLE double sinceStart() { return Benchmark::sinceStart(); }
    Q_INVOKABLE QVariantMap videoSoFar()
    {
        if (!video)
            return {};
        const QVariantMap kept = video->summary();
        video->deleteLater();
        video = nullptr;
        return kept;
    }
    QPointer<VideoTiming> video;
    // Which pass (of those that draw every screen going out through a card together) drew that picture; -1 if none
    // For each frame handed to the pretend card since this was last asked: [which of its own frames it came in,
    // how far into it in milliseconds] (see PretendCard, whose frames are two percent longer than the format's)
    Q_INVOKABLE QVariantList deckLinkHandedAt(QObject *screen)
    {
        auto *sender = qobject_cast<DeckLinkScreen *>(screen);
        QVariantList at;
        if (sender) {
            for (const QPointF &handed : sender->handedAt())
                at << QVariant(QVariantList {handed.x(), handed.y()});
        }
        return at;
    }
    Q_INVOKABLE int deckLinkPass(QObject *screen)
    {
        auto *sender = qobject_cast<DeckLinkScreen *>(screen);
        return sender ? sender->shownPass() : -1;
    }
    // For each frame a Blackmagic screen has handed its card since this was last asked (none are kept before it is
    // first asked): [the pass that drew it; the red, green and blue a quarter of the way across the middle of it;
    // and the same three quarters of the way across]. Two outputs of one screen, side by side, have the same either
    // side of where they meet in the same pass, whatever moves on the screen.
    Q_INVOKABLE QVariantList deckLinkTrail(QObject *screen)
    {
        auto *sender = qobject_cast<DeckLinkScreen *>(screen);
        QVariantList trail;
        if (sender) {
            const QList<DeckLinkScreen::Handed> handed = sender->trail();
            for (const DeckLinkScreen::Handed &frame : handed) {
                trail << QVariant(QVariantList {frame.pass, qRed(frame.quarter), qGreen(frame.quarter), qBlue(frame.quarter),
                                                qRed(frame.threeQuarters), qGreen(frame.threeQuarters), qBlue(frame.threeQuarters)});
            }
        }
        return trail;
    }
    // How much of that picture is see-through (no opacity at all), and how much is red, from 0 to 1 each
    Q_INVOKABLE QVariantList deckLinkShares(QObject *screen)
    {
        auto *sender = qobject_cast<DeckLinkScreen *>(screen);
        const QImage picture = sender ? sender->picture() : QImage();
        if (picture.isNull())
            return {-1, -1};
        qint64 clear = 0;
        for (int row = 0; row < picture.height(); ++row) {
            const QRgb *line = reinterpret_cast<const QRgb *>(picture.constScanLine(row));
            for (int column = 0; column < picture.width(); ++column)
                clear += qAlpha(line[column]) == 0 ? 1 : 0;
        }
        return {double(clear) / (double(picture.width()) * picture.height()),
                redShare(picture.convertToFormat(QImage::Format_RGB32), picture.rect())};
    }
    // What is drawn in another of the app's windows ("stage", "output"), for a script to look through as it does
    // the operator window's own; null where there is no such window
    Q_INVOKABLE QObject *windowContent(const QString &name)
    {
        QQuickWindow *other = named(name.toLatin1().constData());
        return other ? other->contentItem() : nullptr;
    }

    // A drag of files in from another application, sent to the operator window as the
    // desktop would send it. type 0: over the point (entering the window if it had not);
    // 1: dropped there; 2: taken away again. Says what the window answered: "copy",
    // "move" or "link" (what it asks the other application to do with the files), or
    // "refused". `modifiers` are the keys held (Shift asks for a move).
    Q_INVOKABLE QString fileDrag(int type, qreal x, qreal y, const QStringList &paths = {}, int modifiers = 0)
    {
        static QMimeData *data = nullptr;
        const Qt::DropActions offered = Qt::CopyAction | Qt::MoveAction | Qt::LinkAction;
        const Qt::KeyboardModifiers held(modifiers);
        const auto answer = [](const QDropEvent &event) {
            if (!event.isAccepted())
                return QStringLiteral("refused");
            return event.dropAction() == Qt::CopyAction ? QStringLiteral("copy") : event.dropAction() == Qt::MoveAction ? QStringLiteral("move")
                 : event.dropAction() == Qt::LinkAction ? QStringLiteral("link") : QStringLiteral("refused");
        };
        if (type == 2) {
            QDragLeaveEvent leave;
            QCoreApplication::sendEvent(window, &leave);
            delete data;
            data = nullptr;
            return QStringLiteral("left");
        }
        if (!data) {
            data = new QMimeData;
            QList<QUrl> urls;
            for (const QString &path : paths)
                urls << QUrl::fromLocalFile(path);
            data->setUrls(urls);
            QDragEnterEvent enter(QPoint(qRound(x), qRound(y)), offered, data, Qt::LeftButton, held);
            QCoreApplication::sendEvent(window, &enter);
        }
        if (type == 0) {
            QDragMoveEvent move(QPoint(qRound(x), qRound(y)), offered, data, Qt::LeftButton, held);
            QCoreApplication::sendEvent(window, &move);
            return answer(move);
        }
        QDropEvent drop(QPointF(x, y), offered, data, Qt::LeftButton, held);
        QCoreApplication::sendEvent(window, &drop);
        const QString result = answer(drop);
        delete data;
        data = nullptr;
        return result;
    }

    // A client of the app's HTTP API (src/httpapiserver.h), as one on the network would
    // be: sends a request's bytes as they are to a port of this computer and keeps all
    // that comes back, for the script to look at a moment later. (The server is on this
    // same thread: nothing here waits for it.) Returns the connection's number.
    Q_INVOKABLE int httpSend(int port, const QString &request)
    {
        const int id = ++m_lastHttp;
        auto *socket = new QTcpSocket(this);
        m_http.insert(id, socket);
        const QByteArray bytes = request.toUtf8();
        connect(socket, &QTcpSocket::connected, socket, [socket, bytes] { socket->write(bytes); });
        connect(socket, &QTcpSocket::readyRead, this, [this, id, socket] { m_httpReceived[id] += socket->readAll(); });
        socket->connectToHost(QStringLiteral("127.0.0.1"), quint16(port));
        return id;
    }
    // What has come back on that connection so far, a character for each byte (so that
    // a chunk's length, which is in bytes, can be counted off: its words are UTF-8 still,
    // for the script to read as such); and whether the connection is still open
    Q_INVOKABLE QString httpReceived(int id) const { return QString::fromLatin1(m_httpReceived.value(id)); }
    Q_INVOKABLE bool httpOpen(int id) const
    {
        const QTcpSocket *socket = m_http.value(id);
        return socket && socket->state() == QAbstractSocket::ConnectedState;
    }
    // More bytes on a connection httpSend opened, a character for each byte
    Q_INVOKABLE void httpWrite(int id, const QString &latin1)
    {
        if (QTcpSocket *socket = m_http.value(id))
            socket->write(latin1.toLatin1());
    }
    // ProPresenter Remote, played by a script (src/proremote.h): a message sealed under a
    // password in a frame as a client sends it (masked), text (base64) or binary; and
    // the frames that came back after the 101 of the WebSocket's handshake, each
    // {opcode, text}: a text's or binary's message opened under the password, a control
    // frame's payload as hex
    Q_INVOKABLE QString remoteFrame(const QString &password, const QString &json, bool binary)
    {
        const QByteArray sealed = proremote::seal(proremote::key(password), json.toUtf8());
        return QString::fromLatin1(proremote::frame(binary ? proremote::Binary : proremote::Text, binary ? sealed : sealed.toBase64(),
                                                    QByteArray::fromHex("5a3c96e1")));
    }
    Q_INVOKABLE QVariantList remoteMessages(const QString &password, const QString &received)
    {
        const QByteArray bytes = received.toLatin1();
        const qsizetype head = bytes.indexOf("\r\n\r\n");
        QVariantList made;
        if (head < 0)
            return made;
        proremote::FrameReader reader;
        reader.feed(bytes.mid(head + 4));
        while (reader.hasMessage()) {
            const proremote::FrameReader::Message message = reader.take();
            const bool data = message.opcode == proremote::Text || message.opcode == proremote::Binary;
            const QByteArray sealed = message.opcode == proremote::Text ? QByteArray::fromBase64(message.payload) : message.payload;
            made.append(QVariantMap {{"opcode", int(message.opcode)},
                                     {"text", data ? QString::fromUtf8(proremote::open(proremote::key(password), sealed))
                                                   : QString::fromLatin1(message.payload.toHex())}});
        }
        return made;
    }
    // A picture's bytes (as httpReceived gives them, a character for each byte): its
    // size, the colour at each point asked for ([x, y], as "#rrggbb"), and the share of
    // it lighter than a grey; width 0 if the bytes are no picture
    Q_INVOKABLE QVariantMap pictureIn(const QString &latin1, const QVariantList &points, int grey)
    {
        const QImage image = QImage::fromData(latin1.toLatin1()).convertToFormat(QImage::Format_RGB32);
        if (image.isNull())
            return {{"width", 0}, {"height", 0}};
        QVariantList colors;
        for (const QVariant &point : points) {
            const QVariantList xy = point.toList();
            colors.append(QColor(image.pixel(xy.value(0).toInt(), xy.value(1).toInt())).name());
        }
        qint64 lighter = 0;
        for (int y = 0; y < image.height(); ++y) {
            const auto *line = reinterpret_cast<const QRgb *>(image.constScanLine(y));
            for (int x = 0; x < image.width(); ++x)
                lighter += qGray(line[x]) > grey ? 1 : 0;
        }
        return {{"width", image.width()}, {"height", image.height()}, {"colors", colors},
                {"lighter", double(lighter) / double(image.width() * image.height())}};
    }
    Q_INVOKABLE void httpClose(int id)
    {
        if (QTcpSocket *socket = m_http.take(id)) {
            socket->abort();
            socket->deleteLater();
        }
    }

private:
    int m_lastHttp = 0;
    QHash<int, QTcpSocket *> m_http;
    QHash<int, QByteArray> m_httpReceived;
};

TestInput *input()
{
    static TestInput *made = new TestInput;
    return made;
}

const QString scriptName = QStringLiteral("script");
const QString framesName = QStringLiteral("frames");

}

namespace testhook {

void addOptions(QCommandLineParser &parser)
{
    parser.addOptions({QCommandLineOption(scriptName, "For the tests: run this QML script in the operator window (see tests/ui).", "file"),
                       QCommandLineOption(framesName, "For the tests: where the script's pictures go.", "dir")});
}

bool asked(const QCommandLineParser &parser)
{
    return parser.isSet(scriptName);
}

void prepare(QQmlApplicationEngine &engine, const QCommandLineParser &parser, QVariantMap &initial)
{
    engine.rootContext()->setContextProperty("testInput", input());
    if (!asked(parser))
        return;
    initial.insert("remember", qEnvironmentVariable("SP_TEST_REMEMBER") == "1");
    initial.insert("clocksHeld", false);
    initial.insert("outputScreen", qEnvironmentVariableIsEmpty("SP_TEST_SCREEN") ? -1 : qEnvironmentVariableIntValue("SP_TEST_SCREEN"));
    if (qEnvironmentVariable("SP_TEST_WINDOWS") == "0") {
        initial.insert("outputEnabled", false);
        initial.insert("stageEnabled", false);
    }
    if (!qEnvironmentVariableIsEmpty("SP_TEST_WIDTH")) {
        initial.insert("width", qEnvironmentVariableIntValue("SP_TEST_WIDTH"));
        initial.insert("height", qEnvironmentVariableIntValue("SP_TEST_HEIGHT"));
    }
}

void start(QQmlApplicationEngine &engine, QQuickWindow *operatorWindow, const QCommandLineParser &parser)
{
    if (!asked(parser))
        return;
    // The program's own ending is not to be run: main ends the process before it, because Qt now and then crashes
    // there (see the end of main in main.cpp). If it is run after all, every scripted test says so, as a check
    // that failed.
    std::atexit([] {
        std::fputs("  FAILED  the program's own ending was run: main is to end the process before it\n", stdout);
        std::fflush(stdout);
    });
    TestInput *testInput = input();
    testInput->window = operatorWindow;
    testInput->directory = parser.value(framesName);
    operatorWindow->requestActivate();
    const QString file = parser.value(scriptName);
    QTimer::singleShot(1500, operatorWindow, [operatorWindow, file, &engine] {
        QFocusEvent focusIn(QEvent::FocusIn);
        QCoreApplication::sendEvent(operatorWindow, &focusIn);
        auto *component = new QQmlComponent(&engine, QUrl::fromLocalFile(file));
        QObject *test = component->create(qmlContext(operatorWindow));
        if (!test) {
            QTextStream(stdout) << "SCRIPT DID NOT LOAD: " << component->errorString() << "\n";
            QCoreApplication::exit(2);
            return;
        }
        test->setParent(operatorWindow);
        QMetaObject::invokeMethod(test, "run");
    });
}

}

#include "testhook.moc"
