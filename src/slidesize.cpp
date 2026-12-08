#include "slidesize.h"

#include "proconvert.h"

#include <QtMath>

namespace slidesize {

namespace {

// Every slide of a presentation: each cue's slide (a cue has at most one)
template <typename Act>
void eachSlide(rv::data::Presentation *presentation, Act act)
{
    for (rv::data::Cue &cue : *presentation->mutable_cues()) {
        for (rv::data::Action &action : *cue.mutable_actions()) {
            if (action.has_slide() && action.slide().has_presentation())
                act(action.mutable_slide()->mutable_presentation()->mutable_base_slide());
        }
    }
}

const rv::data::Slide *firstSlide(const rv::data::Presentation &presentation)
{
    for (const rv::data::Cue &cue : presentation.cues()) {
        for (const rv::data::Action &action : cue.actions()) {
            if (action.has_slide() && action.slide().has_presentation())
                return &action.slide().presentation().base_slide();
        }
    }
    return nullptr;
}

bool same(const QSizeF &one, const QSizeF &other)
{
    return one.width() == other.width() && one.height() == other.height();
}

// Every size of a font a text keeps, given to `size` and replaced by what it gives: in its
// RTF, which is what is drawn; the box's font, which ProPresenter keeps beside it (from
// its first letters); the font kept with a stretch of the words set in another; and the
// size a stretch had before ProPresenter shrank it to fit its box, so that it grows back
// to the new size and not the old (how much it was shrunk, a share, is left as it is).
// Only what the text has is written: none of these is added to a text without it.
void scaleFonts(rv::data::Graphics::Text *text, const std::function<double(double)> &size)
{
    if (!text->rtf_data().empty())
        text->set_rtf_data(fontsScaled(QByteArray::fromStdString(text->rtf_data()), size).toStdString());
    if (!text->has_attributes())
        return;
    rv::data::Graphics::Text::Attributes *attributes = text->mutable_attributes();
    if (attributes->has_font() && attributes->font().size() > 0)
        attributes->mutable_font()->set_size(size(attributes->font().size()));
    for (rv::data::Graphics::Text::Attributes::CustomAttribute &custom : *attributes->mutable_custom_attributes()) {
        if (custom.has_original_font() && custom.original_font().size() > 0)
            custom.mutable_original_font()->set_size(size(custom.original_font().size()));
        else if (custom.has_original_font_size() && custom.original_font_size() > 0)
            custom.set_original_font_size(size(custom.original_font_size()));
    }
}

} // namespace

QByteArray fontsScaled(const QByteArray &rtf, const std::function<double(double)> &size)
{
    // Read as the RTF reader reads it (rtf.cpp): a backslash and a letter begin a control
    // word, its letters, then a number if it has one; a backslash and anything else is a
    // symbol of two bytes (an apostrophe's two hexadecimal digits that follow are plain
    // characters, and hold no backslash). So "\fswiss" in the font table is a word of its
    // own, and an escaped backslash ("\\fs") is not the start of one.
    const auto letter = [](char c) { return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'); };
    const auto digit = [](char c) { return c >= '0' && c <= '9'; };
    QByteArray out;
    out.reserve(rtf.size() + 16);
    qsizetype pos = 0;
    while (pos < rtf.size()) {
        const char c = rtf.at(pos);
        if (c != '\\' || pos + 1 >= rtf.size()) {
            out.append(c);
            ++pos;
            continue;
        }
        if (!letter(rtf.at(pos + 1))) {
            out.append(rtf.mid(pos, 2));
            pos += 2;
            continue;
        }
        qsizetype end = pos + 1;
        while (end < rtf.size() && letter(rtf.at(end)))
            ++end;
        const QByteArray word = rtf.mid(pos + 1, end - pos - 1);
        qsizetype number = end;
        if (number < rtf.size() && rtf.at(number) == '-')
            ++number;
        while (number < rtf.size() && digit(rtf.at(number)))
            ++number;
        const QByteArray parameter = rtf.mid(end, number - end);
        bool read = false;
        const int halfPoints = parameter.toInt(&read);
        if (word == "fs" && read && halfPoints > 0) {
            // A size in half points, a whole number of them, as Cocoa writes it (and so
            // as ProPresenter keeps it): rounded to the nearest, and never none
            out.append("\\fs");
            out.append(QByteArray::number(qMax(1, qRound(size(halfPoints)))));
        } else {
            out.append(rtf.mid(pos, number - pos));
        }
        pos = number;
    }
    return out;
}

QSizeF of(const rv::data::Slide &slide)
{
    const rv::data::Graphics::Size &size = slide.size();
    return size.width() > 0 && size.height() > 0 ? QSizeF(size.width(), size.height()) : QSizeF(1920, 1080);
}

QSizeF of(const rv::data::Presentation &presentation)
{
    const rv::data::Slide *first = firstSlide(presentation);
    return first ? of(*first) : QSizeF(1920, 1080);
}

bool uniform(const rv::data::Presentation &presentation)
{
    const QSizeF first = of(presentation);
    for (const rv::data::Cue &cue : presentation.cues()) {
        for (const rv::data::Action &action : cue.actions()) {
            if (action.has_slide() && action.slide().has_presentation() && !same(of(action.slide().presentation().base_slide()), first))
                return false;
        }
    }
    return true;
}

bool resize(rv::data::Slide *slide, const QSizeF &to)
{
    const auto fits = [](double side) { return side >= smallest && side <= largest; };
    if (!fits(to.width()) || !fits(to.height()))
        return false;
    const QSizeF from = of(*slide);
    if (same(from, to))
        return false;
    const bool across = to.width() != from.width();
    const bool down = to.height() != from.height();
    // Each measure is multiplied before it is divided, so that a slide made twice the
    // size has its boxes at exactly twice where they were, and made back again they
    // are exactly where they started.
    const auto x = [&](double value) { return value * to.width() / from.width(); };
    const auto y = [&](double value) { return value * to.height() / from.height(); };
    for (rv::data::Slide::Element &each : *slide->mutable_elements()) {
        if (!each.has_element())
            continue;
        // The words by the measure down the slide: a slide made wider or narrower alone
        // has them as they were
        if (down && each.element().has_text())
            scaleFonts(each.mutable_element()->mutable_text(), y);
        if (!each.element().has_bounds())
            continue;
        // (A box that is turned is moved and sized by its box as it is before it is
        // turned, which is what the file keeps; turned, it keeps its angle.)
        rv::data::Graphics::Rect *bounds = each.mutable_element()->mutable_bounds();
        // Only the parts the file has are written, so that none is added to it with
        // nothing in it.
        if (bounds->has_origin()) {
            if (across)
                bounds->mutable_origin()->set_x(x(bounds->origin().x()));
            if (down)
                bounds->mutable_origin()->set_y(y(bounds->origin().y()));
        }
        if (bounds->has_size()) {
            if (across)
                bounds->mutable_size()->set_width(x(bounds->size().width()));
            if (down)
                bounds->mutable_size()->set_height(y(bounds->size().height()));
            proconvert::refitOutline(each.mutable_element());
        }
    }
    // A guide across the slide is so far down it, and one up it so far across (A GUESS
    // at what the two orientations are, the app drawing no guides of its own)
    for (rv::data::AlignmentGuide &guide : *slide->mutable_guidelines()) {
        const bool horizontal = guide.orientation() == rv::data::AlignmentGuide::GUIDELINE_ORIENTATION_HORIZONTAL;
        if (horizontal ? down : across)
            guide.set_location(horizontal ? y(guide.location()) : x(guide.location()));
    }
    slide->mutable_size()->set_width(to.width());
    slide->mutable_size()->set_height(to.height());
    return true;
}

int resize(rv::data::Presentation *presentation, const QSizeF &to)
{
    int changed = 0;
    eachSlide(presentation, [&](rv::data::Slide *slide) {
        if (resize(slide, to))
            ++changed;
    });
    return changed;
}

} // namespace slidesize
