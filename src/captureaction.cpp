#include "captureaction.h"

namespace captureaction {

namespace {

using Action = rv::data::Action;

QString text(const std::string &value)
{
    return QString::fromStdString(value);
}

QString quoted(const QString &name)
{
    return name.isEmpty() ? QStringLiteral("(unnamed)") : QStringLiteral("“%1”").arg(name);
}

} // namespace

bool isCapture(const Action &action)
{
    return action.has_capture();
}

QVariantMap describe(const Action &action)
{
    if (!isCapture(action))
        return {};
    const bool stop = action.capture().has_stop();
    const rv::data::CollectionElementType &preset = action.capture().start().preset_identification();
    const QString presetId = stop ? QString() : text(preset.parameter_uuid().string());
    const QString presetName = stop ? QString() : text(preset.parameter_name());
    const bool named = !presetId.isEmpty() || !presetName.isEmpty();
    return {
        {"kind", QStringLiteral("capture")},
        {"stop", stop},
        {"presetId", presetId},
        {"presetName", presetName},
        {"title", stop ? QStringLiteral("Stop the capture")
                       : named ? QStringLiteral("Start the capture as the preset %1 has it").arg(quoted(presetName)) : QStringLiteral("Start the capture")},
        {"label", stop ? QStringLiteral("Stop Capture") : named ? QStringLiteral("Start Capture: ") + presetName : QStringLiteral("Start Capture")},
    };
}

QString build(const QVariantMap &wanted, Action *action)
{
    if (wanted.value("kind").toString() != QLatin1String("capture"))
        return QStringLiteral("That is not a capture action");
    action->set_type(Action::ACTION_TYPE_CAPTURE);
    if (wanted.value("stop").toBool()) {
        // (One that stops already is left as it is: whether ProPresenter is to ask first
        // is in it)
        if (!action->capture().has_stop())
            action->mutable_capture()->mutable_stop();
        return {};
    }
    auto *start = action->mutable_capture()->mutable_start();
    const QString preset = wanted.value("presetId").toString();
    if (preset.isEmpty()) {
        start->clear_preset_identification();
    } else {
        auto *named = start->mutable_preset_identification();
        named->mutable_parameter_uuid()->set_string(preset.toStdString());
        named->set_parameter_name(wanted.value("presetName").toString().toStdString());
    }
    return {};
}

} // namespace captureaction
