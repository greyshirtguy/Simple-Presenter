#pragma once

#include "presentation.pb.h"

#include <QByteArray>
#include <QSizeF>

#include <functional>

// The size of a presentation's slides, and making them another size: ProPresenter's
// presentation size (its resolution), which its editor sets in its Presentation tab.
//
// ProPresenter keeps a size with every slide (Slide.size, in its own pixels: 1920 by
// 1080 for most), and everything on the slide is placed and sized in those pixels. A
// screen draws a slide as large as it fits, in its own proportions, so a slide the size
// of its screen fills it, and a 1920 by 1080 slide on a screen of two outputs side by
// side (3840 by 1080, ProPresenter's combined screen) fills the middle half of it. The
// presentation has no size of its own in the file: its size is its slides'. What
// ProPresenter shows of it (KNOWN, from its help, "Warning Signs in ProPresenter"): the
// editor's Presentation tab has the size, and a yellow warning sign where it is the size
// of none of the workspace's screens, which is also on the presentation's title bar
// over its slides, and is clicked to pick the size of one of the screens.
//
// Here the presentation's size is its first slide's (A GUESS at which slide ProPresenter
// goes by, where they differ: few presentations have slides of more than one size).
//
// Making the slides another size (resize) makes every slide of the presentation that
// size, and moves and sizes what is on each with it, across and down each by its own
// measure: a slide made twice as wide has every box twice as wide, and twice as far from
// its left edge, and as high and as far down as it was. That is the boxes (an outline is
// drawn in its box, and goes with it; a rounded rectangle's is made again for its new
// proportions, see proconvert::refitOutline) and the slide's guides.
//
// The words are made larger or smaller by the measure down the slide: a slide made 3840
// by 1024 from 1920 by 1080 has its words 1024/1080 the size they were, and one made
// 3840 by 1080 (wider alone) has them the size they were. That is every size of a font
// the text keeps (see scaleFonts in slidesize.cpp); the outline of letters, which
// ProPresenter measures as a share of their size, goes with them. Everything else is
// left as it was: a text box's margins, its line spacing and the space between its
// letters, the outline and the shadow of a box or of words, feathering.
//
// What is KNOWN of ProPresenter's: the maintainer tried it (2026-12-08), a presentation
// made 3840 by 1024 from 1920 by 1080 in ProPresenter, and it "scaled the font down by
// (1024/1080)". Boxes moved and sized with the slide across and down is what they saw
// of it too. Which measure the words go by is A GUESS: that one case fits the measure
// down the slide, and fits the less of the two measures as well. The measure down is
// taken because a slide made another size and then given its old size back has its
// words as they were, which by the less of the two it would not (made twice as wide
// they would keep their size, and made back they would be halved); and ProPresenter's
// file has a way of sizing letters "by document height" (Text.Attributes'
// CharacterSizeMode), which says that it thinks of a slide's words by its height. That
// nothing else of the text is changed is A GUESS, and so is moving the guides with the
// slide.
//
// A slide that is the size it is to be already, or a slide that says no size and is to
// be 1920 by 1080 (which is what such a slide is taken to be, and drawn at), is left
// exactly as it is: nothing is written into a file that it did not need.
//
// Plain functions on the file's own messages, with nothing of the windows or the disk in
// them (tests/unit/tst_presentationedit). The editor (PresentationEditor::setSlideSize)
// and the presentation's title bar (ProDocument::setSlideSize) both make the change
// through these.
namespace slidesize {

// The smallest and largest a side of a slide can be made here (this app's own limits:
// sixteen times an HD screen is more than any screen there is)
constexpr double smallest = 16;
constexpr double largest = 16384;

// A slide's size, or 1920 by 1080 for a slide that says none (as it is drawn)
QSizeF of(const rv::data::Slide &slide);
// A presentation's size: its first slide's, or 1920 by 1080 for one with no slides
QSizeF of(const rv::data::Presentation &presentation);
// Whether all of a presentation's slides are one size
bool uniform(const rv::data::Presentation &presentation);

// Makes a slide this size, and what is on it with it, as above. Returns whether it
// changed anything. A size that is not one a slide can be (see smallest and largest)
// changes nothing.
bool resize(rv::data::Slide *slide, const QSizeF &to);
// The same for every slide of a presentation. Returns how many were changed.
int resize(rv::data::Presentation *presentation, const QSizeF &to);

// An RTF as ProPresenter keeps a text's words in, with the size of every font in it (an
// \fs control word's number, in half points) given to `size` and replaced by what it
// gives, rounded to a whole half point and never less than one. Not another byte of it
// is changed, so that what this app does not read of the RTF (lists, tab stops,
// indents) stays as ProPresenter wrote it, which writing the words again from what the
// app reads of them (writeRtf) would not leave.
QByteArray fontsScaled(const QByteArray &rtf, const std::function<double(double)> &size);

} // namespace slidesize
