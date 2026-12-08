import QtQuick
import SimplePresenterApp
import "lib.js" as Lib

// The size of a presentation's slides (src/slidesize.h): ProPresenter's presentation size, its warning sign where it
// is no screen's, and the slides made another size, the boxes moved and sized across and down each by itself and the
// words sized by the measure down the slide alone. On Demo, with two presentations of the test's own (run.py's
// prepare_combined: a slide of 1920 by 1080 with a block 660 by 340 at its left edge, "Left Edge", and one at its
// right edge, "Right Edge").
// The workspace's one audience screen, 1920 by 1080: no sign over a presentation of that size. Made two outputs side
// by side, 3840 by 1080: the sign, drawn, at the left of the presentation's other buttons; the slide drawn in the
// middle half of the screen, as the operator's preview shows. The sign clicked: the screens' sizes; the screen's
// picked: every slide 3840 by 1080, the block at 0 and 1320 wide, as high and as far down as it was; the sign gone;
// the slide drawn across the whole screen. Then the editor's Presentation tab, on "Right Edge": the size, Custom,
// the sign, drawn, and the copyright details under them; the screen picked: the slides 3840 by 1080 as one step to
// undo, the block at 2520, drawn in the right third of the editor's slide; words typed in a new text box; a height
// typed, 2160: the block twice as far down and twice as high, the words twice the size and drawn twice as high, and
// the sign again; undone, the words the size they were; undone to the start, as it was. after_slidesize in run.py
// reads the two files.
QtObject {
    id: t

//COMMON
    function rgb(c) {
        c = String(c)
        return { r: parseInt(c.substring(1, 3), 16), g: parseInt(c.substring(3, 5), 16), b: parseInt(c.substring(5, 7), 16), text: c }
    }

    function near(pixel, r, g, b) {
        return Math.abs(pixel.r - r) < 60 && Math.abs(pixel.g - g) < 60 && Math.abs(pixel.b - b) < 60
    }

    // A pixel of the operator's preview of the screen, at a share of its width and height
    function previewPixel(x, y) {
        const preview = named("previewSlide")
        const at = preview.mapToItem(null, preview.width * x, preview.height * y)
        return rgb(testInput.windowPixel(at.x, at.y))
    }

    // A point of the slide in the editor, in the slide's own pixels, as the window draws it
    function canvasPixel(x, y) {
        const canvas = editScreen.canvas
        const at = canvas.mapToItem(null, canvas.originX + x * canvas.u, canvas.originY + y * canvas.u)
        return rgb(testInput.windowPixel(at.x, at.y))
    }

    // Whether a warning sign (WarningGlyph, 16 across) is drawn: its yellow, left of its mark and low in the triangle
    function signDrawn(glyph) {
        if (!glyph)
            return false
        const at = glyph.mapToItem(null, 4.5, 12.5)
        const pixel = rgb(testInput.windowPixel(at.x, at.y))
        return pixel.r > 200 && pixel.g > 150 && pixel.b < 120
    }

    function glyphIn(root) {
        return root ? Lib.find(root, item => item.implicitWidth === 16 && item.implicitHeight === 16 && item.visible) : null
    }

    function block() {
        return Array.from(editScreen.canvas.elements).find(e => e.name === "Block")
    }

    // The new text box of the test's own words
    function words() {
        return Array.from(editScreen.canvas.elements).find(e => e.name !== "Block")
    }

    function wordsSize() {
        const e = words()
        return e ? testInput.runsOf(e.text)[0].size : 0
    }

    // How high the words of a text box are drawn in the editor, in the slide's own pixels: from the first to the last row
    // of the window with anything light in it, in the middle of the box (clear of its outline and its handles) and left of
    // the block (which is light too)
    function drawnHeight(e) {
        const canvas = editScreen.canvas
        const right = Math.min(e.x + e.width * 0.9, block().x - 40)
        const at = canvas.mapToItem(null, canvas.originX + (e.x + e.width * 0.1) * canvas.u, canvas.originY + e.y * canvas.u)
        const width = (right - e.x - e.width * 0.1) * canvas.u
        const rows = e.height * canvas.u
        let top = -1
        let bottom = -1
        for (let row = 8; row < rows - 8; ++row) {
            if (testInput.windowLighter(at.x, at.y + row, width, 1, 128) > 0) {
                if (top < 0)
                    top = row
                bottom = row
            }
        }
        return top < 0 ? 0 : (bottom - top + 1) / canvas.u
    }

    function choices() {
        const choice = named("slideSizeChoice")
        const list = []
        for (let i = 0; i < choice.count; ++i)
            list.push(choice.textAt(i))
        return list.join("|")
    }

    function run() {
        steps = [
            () => {
                kept.screen = Screens.audience[0].id
                check("(one audience screen, of 1920 by 1080, to begin with)", Screens.audience.length === 1
                      && Screens.audience[0].width === 1920 && Screens.audience[0].height === 1080, JSON.stringify(Screens.audience.map(s => [s.width, s.height])))
                openEntry(entry("Left Edge"))
                return 800
            },
            () => {
                const sign = named("gridSizeWarning")
                check("a presentation the size of a screen has no warning sign over it", sign !== null && !sign.active && !sign.visible)
                // The screen made two outputs side by side
                Screens.setArrangement(kept.screen, 2, 1)
                return 900
            },
            () => {
                kept.name = Screens.audience[0].name
                check("(the screen is 3840 by 1080 now)", Screens.audience[0].width === 3840 && Screens.audience[0].height === 1080)
                const sign = named("gridSizeWarning")
                check("a presentation of 1920 by 1080 now has ProPresenter's warning sign over it, at the left of its other buttons",
                      sign.active && sign.visible && sign.mapToItem(null, 0, 0).x < named("destinationButton").mapToItem(null, 0, 0).x)
                check("the sign is drawn, yellow", signDrawn(glyphIn(sign)))
                pickPreviewScreen(kept.screen)
                goLive(0)
                return 1200
            },
            () => {
                check("the slide is drawn in the middle half of the screen: the block at its left edge a third of the way across",
                      near(previewPixel(0.33, 0.5), 255, 0, 255) && near(previewPixel(0.1, 0.5), 0, 0, 0),
                      previewPixel(0.33, 0.5).text + " " + previewPixel(0.1, 0.5).text)
                testInput.grab("1-sign")
                click(centre(named("gridSizeWarning")))
                return 500
            },
            () => {
                kept.row = kept.name + " (3840 × 1080)"
                check("clicked, the sign offers the screens' sizes", menu.opened && labels() === "[Presentation Size], (note), --, " + kept.row, labels())
                testInput.grab("2-menu")
                click(menuRow(kept.row))
                return 1200
            },
            () => {
                check("every slide is 3840 by 1080 now", document.slides.length === 1 && document.slides.every(s => s.width === 3840 && s.height === 1080),
                      JSON.stringify(document.slides.map(s => [s.width, s.height])))
                const element = Array.from(document.slides[0].elements).find(e => e.name === "Block")
                check("the block moved and sized across alone: at 0 and 1320 wide, as far down and as high as it was",
                      element && element.x === 0 && element.width === 1320 && element.y === 370 && element.height === 340,
                      element ? [element.x, element.y, element.width, element.height].join() : "none")
                check("and the warning sign is gone", !named("gridSizeWarning").active)
                goLive(0)
                return 1200
            },
            () => {
                check("the slide is drawn across the whole screen: the block at its left edge, a third of it across",
                      near(previewPixel(0.05, 0.5), 255, 0, 255) && near(previewPixel(0.3, 0.5), 255, 0, 255)
                      && near(previewPixel(0.4, 0.5), 0, 0, 0) && near(previewPixel(0.9, 0.5), 0, 0, 0),
                      [0.05, 0.3, 0.4, 0.9].map(x => previewPixel(x, 0.5).text).join(" "))
                testInput.grab("3-resized")
                clearSlide()
                // ---- The editor's Presentation tab, on the other presentation
                openEntry(entry("Right Edge"))
                return 600
            },
            () => {
                startEditing(entry("Right Edge"), document.slides[0].id)
                return 1000
            },
            () => {
                check("the editor has a Presentation tab for a presentation", named("tabPresentation") !== null && named("tabPresentation").visible)
                click(centre(named("tabPresentation")))
                return 600
            },
            () => {
                check("the tab has the size, 1920 × 1080, which is no screen's: Custom", named("slideWidth").text === "1920"
                      && named("slideHeight").text === "1080" && named("slideSizeChoice").currentText === "Custom",
                      [named("slideWidth").text, named("slideHeight").text, named("slideSizeChoice").currentText].join(" "))
                const tab = named("tabPresentation")
                const name = Lib.find(tab, item => item.text === "Presentation")
                check("the tab's name fits in it, picked (and so bold)", name !== null && name.font.bold && name.implicitWidth <= tab.width - 8,
                      name ? name.implicitWidth + " in " + tab.width : "none")
                check("the screens are offered by name and size, and Custom", choices() === kept.row + "|Custom", choices())
                check("the warning sign is there, drawn", named("editorSizeWarning").visible && signDrawn(glyphIn(named("editorSizeWarning"))))
                check("and the copyright details under them", named("copyright-title") !== null && named("copyright-title").visible
                      && named("copyright-title").mapToItem(null, 0, 0).y > named("slideSizeChoice").mapToItem(null, 0, 0).y)
                check("(the block at 1260, 660 wide, to begin with)", block() && block().x === 1260 && block().width === 660)
                testInput.grab("4-tab")
                named("slideSizeChoice").activated(0)
                return 1200
            },
            () => {
                const size = editScreen.editor.slideSize
                const b = block()
                check("the screen picked, the slides are 3840 by 1080, as one step to undo", size.width === 3840 && size.height === 1080
                      && size.uniform === true && editScreen.editor.canUndo, JSON.stringify(size))
                check("the block at 2520 and 1320 wide, as far down and as high as it was", b && b.x === 2520 && b.width === 1320 && b.y === 370
                      && b.height === 340, b ? [b.x, b.y, b.width, b.height].join() : "none")
                check("the editor draws the slide at its new shape, the block in its right third", editScreen.canvas.slideWidth === 3840
                      && near(canvasPixel(3200, 540), 0, 255, 255) && near(canvasPixel(1200, 540), 0, 0, 0),
                      canvasPixel(3200, 540).text + " " + canvasPixel(1200, 540).text)
                check("the size is the screen's now, and the warning sign is gone", named("slideSizeChoice").currentText === kept.row
                      && named("slideWidth").text === "3840" && !named("editorSizeWarning").visible, named("slideSizeChoice").currentText)
                testInput.grab("5-wider")
                // Words, in a text box of their own
                editScreen.canvas.addText()
                testInput.type("Words")
                testInput.key(Qt.Key_Escape)
                return 900
            },
            () => {
                editScreen.canvas.selectedId = ""
                return 600
            },
            () => {
                kept.size = wordsSize()
                kept.drawn = words() ? drawnHeight(words()) : 0
                check("(words in a text box of their own, drawn)", words() && testInput.runsOf(words().text).map(r => r.text).join("") === "Words"
                      && kept.size > 0 && kept.drawn > 0, kept.size + " points, drawn " + kept.drawn)
                // A height typed: twice as high
                const field = named("slideHeight")
                field.text = "2160"
                field.editingFinished()
                editScreen.canvas.selectedId = ""
                return 1200
            },
            () => {
                const b = block()
                check("a height typed: the block twice as far down and twice as high, and across as it was", editScreen.editor.slideSize.height === 2160
                      && b && b.y === 740 && b.height === 680 && b.x === 2520 && b.width === 1320, b ? [b.x, b.y, b.width, b.height].join() : "none")
                check("the size is no screen's: Custom, and the warning sign again", named("slideSizeChoice").currentText === "Custom"
                      && named("editorSizeWarning").visible)
                const drawn = words() ? drawnHeight(words()) : 0
                check("the words are twice the size, made twice as high", wordsSize() === kept.size * 2, wordsSize() + " from " + kept.size)
                check("and are drawn twice as high in the editor", drawn > kept.drawn * 1.7 && drawn < kept.drawn * 2.3, drawn + " from " + kept.drawn)
                testInput.grab("6-higher")
                editScreen.canvas.undo()
                return 900
            },
            () => {
                check("undone, 3840 by 1080 again, the words the size they were", editScreen.editor.slideSize.height === 1080 && block() && block().y === 370
                      && wordsSize() === kept.size, wordsSize())
                // The words and the size from the screen undone too: each step there is
                for (let i = 0; i < 10 && editScreen.editor.canUndo; ++i)
                    editScreen.canvas.undo()
                return 900
            },
            () => {
                const b = block()
                check("undone to the start, as it was: 1920 by 1080, the block at 1260 and 660 wide, and no words", editScreen.editor.slideSize.width === 1920
                      && b && b.x === 1260 && b.width === 660 && named("slideSizeChoice").currentText === "Custom" && !words() && !editScreen.editor.canUndo)
                stopEditing()
                return 900
            },
        ]
        next()
    }

    Component.onCompleted: run()
}
