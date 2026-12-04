#pragma once

#include "richtext.h"

#include <QFont>
#include <QList>
#include <QPainterPath>
#include <QRectF>

class QTextDocument;

// How styled text is laid out, in one place, so that what is drawn on a slide and what a
// text editor laid over it believes about where every character is are the same thing.
// Everything is in slide units. One exception: justified text is drawn on the slide as
// if aligned left, unstretched, while the editor's document is given the justified
// alignment, so in a justified paragraph the two place characters differently.

// The font a run is drawn in.
QFont fontFor(const TextRun &run);

struct TextLayoutResult
{
    // The glyphs of one run, with its underline and strikethrough if it has them.
    struct Outline
    {
        // One glyph where it stands: its outline, which glyph of its font it is, where
        // it was put, and what it covers
        struct Piece
        {
            QPainterPath path;
            quint32 glyph = 0;
            QPointF position;
            QRectF bounds;
        };

        QPainterPath path;
        TextRun format;
        // The same glyph by glyph, if the layout was asked for that way and the run
        // has no underline or strikethrough, which belong to no one glyph
        QList<Piece> pieces;
    };

    QList<Outline> outlines;
    // One for each line that has text: where it is, and how wide its text is.
    QList<QRectF> lines;
    // Which way each of those lines is aligned in the box: 0 left, 0.5 centred, 1 right.
    QList<qreal> lineAlignments;
    qreal height = 0;
};

// Lays the text out in a box `width` wide, with its top at 0. Lines are stacked the way
// QTextDocument stacks them, which is what a TextEdit shows.
//
// Two things are remembered, because the same work comes round again and again. The
// outline of each glyph is kept by font and glyph: getting outlines from a font is most
// of the cost of a layout, and since layout is always in slide units, every slide of a
// presentation asks for the same letters of the same font at the same size. And whole
// layouts are kept by text and width, the most recently used few hundred: one slide is
// laid out for its thumbnail, for the preview and for the output, and again whenever a
// list it is in is rebuilt. Safe to call from several threads at once, which happens:
// each window draws on a thread of its own.
//
// With `byGlyph` each run's glyphs are also given one by one (Outline::pieces). That is
// for text that changes many times a second, a timer's, of which only the glyphs that
// have changed are then drawn again (see StrokedText). Such a layout is not kept: the
// next one asked for will be for other text.
TextLayoutResult layoutText(const RichText &text, qreal width, bool byGlyph = false);

// The lines and the height of the text as layoutText() lays it out, and not its glyphs,
// which are most of the cost; and not kept. For asking many times whether text fits a
// box, as Bible mode does of a passage (src/bibles.h), where every layout kept would put
// out one of the slides' that is wanted again.
TextLayoutResult measureText(const RichText &text, qreal width);

// The text with every size in it multiplied by `by`.
RichText scaledText(RichText text, qreal by);

// What to multiply the sizes in a text by for it to suit a box, in the way ProPresenter
// can set a text box to: `fit` is 2 for smaller if the text does not fit, 3 for larger
// if there is room for it to be, 4 for either, and anything else for no change, as the
// file format numbers them. Text fits if it is no taller than the box when broken into
// lines at the box's width, and none of its lines (a word too long to break) is wider.
// It is found by laying the text out at one size after another, a dozen or so times.
qreal fittingScale(const RichText &text, const QSizeF &room, int fit);

// Puts the text into a document that lays out as layoutText() does. Every stretch of the
// document carries the whole format of its run, so text typed beside it takes that
// format and nothing of it is lost on the way back out. The document is for editing
// over the real drawing, not for showing: colours and decorations are not in it.
void toDocument(const RichText &text, QTextDocument *document);
RichText fromDocument(const QTextDocument *document);
// The same, for a document that is itself what is looked at: a slide's notes, which are
// typed in a plain box of text and drawn nowhere else. Each stretch also has its
// colour, its underline and its strike-through as the document draws such things.
// fromDocument reads either kind back alike.
void toShownDocument(const RichText &text, QTextDocument *document);
