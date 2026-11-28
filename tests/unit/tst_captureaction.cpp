// ProPresenter's Capture action (src/captureaction.h): a start and a stop read as the
// file format has them, told in words; made new; one changed into the other; and what a
// stop of ProPresenter's holds kept when the action is made a stop again.

#include "captureaction.h"

#include <QTest>

using rv::data::Action;

namespace {

// A start that names a preset, as ProPresenter's file format has one
Action startWithPreset()
{
    Action action;
    action.mutable_uuid()->set_string("A1A1A1A1-0000-0000-0000-000000000001");
    action.set_isenabled(true);
    action.set_type(Action::ACTION_TYPE_CAPTURE);
    auto *preset = action.mutable_capture()->mutable_start()->mutable_preset_identification();
    preset->mutable_parameter_uuid()->set_string("52A65336-780A-4E0E-B6E1-59C82932839C");
    preset->set_parameter_name("Sunday stream");
    return action;
}

// A stop that asks first
Action stopThatAsks()
{
    Action action;
    action.mutable_uuid()->set_string("A1A1A1A1-0000-0000-0000-000000000002");
    action.set_isenabled(true);
    action.set_type(Action::ACTION_TYPE_CAPTURE);
    action.mutable_capture()->mutable_stop()->set_shows_alert_before_stopping(true);
    return action;
}

}

class CaptureActionTest : public QObject
{
    Q_OBJECT

private slots:
    void aStartIsRead()
    {
        const Action action = startWithPreset();
        QVERIFY(captureaction::isCapture(action));
        const QVariantMap map = captureaction::describe(action);
        QCOMPARE(map.value("kind").toString(), QStringLiteral("capture"));
        QCOMPARE(map.value("stop").toBool(), false);
        QCOMPARE(map.value("presetId").toString(), QStringLiteral("52A65336-780A-4E0E-B6E1-59C82932839C"));
        QCOMPARE(map.value("presetName").toString(), QStringLiteral("Sunday stream"));
        QCOMPARE(map.value("title").toString(), QStringLiteral("Start the capture as the preset “Sunday stream” has it"));
        QCOMPARE(map.value("label").toString(), QStringLiteral("Start Capture: Sunday stream"));
    }

    void aStopIsRead()
    {
        const QVariantMap map = captureaction::describe(stopThatAsks());
        QCOMPARE(map.value("stop").toBool(), true);
        QCOMPARE(map.value("presetId").toString(), QString());
        QCOMPARE(map.value("title").toString(), QStringLiteral("Stop the capture"));
        QCOMPARE(map.value("label").toString(), QStringLiteral("Stop Capture"));
    }

    void anotherKindIsNotOne()
    {
        Action action;
        action.set_type(Action::ACTION_TYPE_MACRO);
        action.mutable_macro();
        QVERIFY(!captureaction::isCapture(action));
        QVERIFY(captureaction::describe(action).isEmpty());
        QVERIFY(!captureaction::build({{"kind", "macro"}}, &action).isEmpty());
        QVERIFY(action.has_macro());
    }

    // New ones: a start as it is set, a start as a preset has it, and a stop
    void newOnes()
    {
        Action plain;
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", false}}, &plain), QString());
        QCOMPARE(plain.type(), Action::ACTION_TYPE_CAPTURE);
        QVERIFY(plain.capture().has_start());
        QVERIFY(!plain.capture().start().has_preset_identification());
        QCOMPARE(captureaction::describe(plain).value("title").toString(), QStringLiteral("Start the capture"));
        QCOMPARE(captureaction::describe(plain).value("label").toString(), QStringLiteral("Start Capture"));

        Action preset;
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", false}, {"presetId", "P1"}, {"presetName", "Stream small"}}, &preset), QString());
        QCOMPARE(preset.capture().start().preset_identification().parameter_uuid().string(), std::string("P1"));
        QCOMPARE(preset.capture().start().preset_identification().parameter_name(), std::string("Stream small"));

        Action stop;
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", true}}, &stop), QString());
        QVERIFY(stop.capture().has_stop());
        QVERIFY(!stop.capture().stop().shows_alert_before_stopping());
    }

    // Changed: a start made a stop and back, a preset taken off; and a stop that asks
    // first, made a stop again, still asks, with the rest of the action as it was
    void changed()
    {
        Action action = startWithPreset();
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", false}, {"presetId", ""}}, &action), QString());
        QVERIFY(action.capture().has_start());
        QVERIFY(!action.capture().start().has_preset_identification());
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", true}}, &action), QString());
        QVERIFY(action.capture().has_stop());
        QVERIFY(!action.capture().has_start());
        QCOMPARE(action.uuid().string(), std::string("A1A1A1A1-0000-0000-0000-000000000001"));
        QVERIFY(action.isenabled());
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", false}, {"presetId", "P2"}, {"presetName", "Other"}}, &action), QString());
        QVERIFY(action.capture().has_start());
        QCOMPARE(captureaction::describe(action).value("presetId").toString(), QStringLiteral("P2"));

        Action asks = stopThatAsks();
        const std::string before = asks.SerializeAsString();
        QCOMPARE(captureaction::build({{"kind", "capture"}, {"stop", true}}, &asks), QString());
        QCOMPARE(asks.SerializeAsString(), before);
    }
};

QTEST_GUILESS_MAIN(CaptureActionTest)
#include "tst_captureaction.moc"
