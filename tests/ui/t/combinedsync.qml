import QtQuick
import SimplePresenterApp
import "lib.js" as Lib

// The two outputs of a combined screen are handed the same moment of whatever moves on it, between the same two of
// their cards' frames (src/decklinkformats.h, "The outputs of one screen"; MediaFeeds and FrameSource in
// src/framerelay.h), with the two card outputs the app pretends for the tests (SP_TEST_DECKLINK), whose frames begin
// three milliseconds apart. The first audience screen, the one whose scene plays the videos, made Combined, each of
// its outputs a card output at 1080p59.94: by Automatic they are drawn by the frames of the one whose frames begin
// first, as the settings say beside each, with how far apart their frames begin, and the log says once. What each
// output is handed is kept pass by pass (testInput.deckLinkTrail: the colours a quarter and three quarters of the way
// across), and after every pass the left output's colour near its right edge is held against the right output's near
// its left: either side of where the two meet on a wall. Through twenty seconds of a video every frame of which is
// another flat grey, they are never apart, and every pass hands both their frames three milliseconds apart in their
// cards' frames, which is as near as outputs that far apart can be, and never the rest of a frame apart; the same with
// the two outputs the other way round. Nor are they apart through dissolves between a dark and a light picture, nor
// cuts between them, nor cuts and dissolves between slides that are a bar of colour across the whole slide. And by
// Automatic, another screen going out through a card at their rate is drawn by the same frames, in the same passes.
QtObject {
    id: t

//COMMON
    readonly property string media: "@WORKSPACES@".replace(/WorkSpaces$/, "media")

    function whole() {
        return Screens.audience.find(screen => screen.id === kept.id) ?? null
    }

    function sender(index) {
        const screen = whole()
        return screen && screen.parts[index] ? senders[screen.parts[index].key] ?? null : null
    }

    function picture(name) {
        Show.showMedia({ name: name, path: media + "/" + name, source: "file://" + media + "/" + name, video: false })
    }

    function video() {
        Show.showMedia({ name: "Steps.mp4", path: media + "/Steps.mp4", source: "file://" + media + "/Steps.mp4", video: true, loops: true })
    }

    // What the outputs have been handed until now is let go of (and from the first time, kept)
    function forget() {
        testInput.deckLinkTrail(sender(0))
        testInput.deckLinkTrail(sender(1))
        testInput.deckLinkHandedAt(sender(0))
        testInput.deckLinkHandedAt(sender(1))
    }

    // What became of the two outputs since forget(): after how many passes each had been handed something (`passes`),
    // after how many of those the left's colour near its right edge and the right's near its left were apart (`apart`,
    // and by how much at most, `furthest`), how many passes drew only one of them (`alone`: nothing is apart for it,
    // if what it drew had not changed), and how many times what the left showed there changed (`changes`). And of the
    // passes that handed both their frames (`both`): how far apart in their cards' frames at most (`handedApart`, in
    // milliseconds: how far apart what a pass handed them goes out), and in how many either was handed its frame
    // within a millisecond of one of its card's frames beginning (`close`), for a card's frame of `period`.
    function seam(period) {
        const passes = taken()
        const got = { passes: 0, apart: 0, furthest: 0, alone: 0, changes: 0, both: 0, handedApart: 0, close: 0 }
        let left = null
        let right = null
        let before = ""
        for (const pass of Object.keys(passes).map(Number).sort((a, b) => a - b)) {
            const drawn = passes[pass]
            left = drawn.left ?? left
            right = drawn.right ?? right
            if (!left || !right)
                continue
            ++got.passes
            if (!drawn.left || !drawn.right)
                ++got.alone
            const by = Math.max(Math.abs(left[4] - right[1]), Math.abs(left[5] - right[2]), Math.abs(left[6] - right[3]))
            got.furthest = Math.max(got.furthest, by)
            if (by > 8)
                ++got.apart
            const now = left.slice(4).join(",")
            if (now !== before)
                ++got.changes
            before = now
            if (drawn.leftAt !== undefined && drawn.rightAt !== undefined) {
                ++got.both
                got.handedApart = Math.max(got.handedApart, Math.abs(drawn.leftAt - drawn.rightAt))
                if (Math.min(drawn.leftAt, period - drawn.leftAt, drawn.rightAt, period - drawn.rightAt) < 1)
                    ++got.close
            }
        }
        got.handedApart = Math.round(got.handedApart * 10) / 10
        return got
    }

    // What the two outputs were handed since forget(), pass by pass, with where in its card's own frames each was
    // handed it (the pretend card keeps that for each frame handed to it, in the order they were: the same order as
    // the passes that drew them): { pass: { left: [pass, colours...], right: ..., leftAt: ms into its frame, rightAt } }
    function taken() {
        const passes = {}
        for (const side of ["left", "right"]) {
            const output = sender(side === "left" ? 0 : 1)
            const trail = testInput.deckLinkTrail(output)
            const at = testInput.deckLinkHandedAt(output)
            for (let i = 0; i < trail.length; ++i) {
                const pass = trail[i][0]
                if (!passes[pass])
                    passes[pass] = {}
                passes[pass][side] = trail[i]
                // (Counted from the end: the last to be handed over may not have been yet)
                const handed = at[i - (trail.length - at.length)]
                if (handed)
                    passes[pass][side + "At"] = handed[1]
            }
        }
        return passes
    }

    function statusOf(row) {
        const rows = Lib.findAll(named("screensSettings"), item => String(item.objectName) === "screenRow" && item.visible)
        const status = rows[row] ? Lib.find(rows[row], item => String(item.objectName) === "screenStatus") : null
        return status ? String(status.text) : ""
    }

    function run() {
        // A frame of the pretend outputs at 59.94, which are two percent slow, in milliseconds
        kept.period = 1001 / 60 * 1.02
        steps = [
            () => {
                DeckLink.refresh()
                kept.id = Screens.audience[0].id
                Screens.setArrangement(kept.id, 2, 1)
                return 600
            },
            () => {
                Screens.setPartOutput(kept.id, 0, { output: "decklink", display: "", decklinkOutput: "pretend-1", decklinkName: "DeckLink Duo (1)",
                                                    decklinkFormat: "1080p59.94", decklinkAlpha: "none" })
                Screens.setPartOutput(kept.id, 1, { output: "decklink", display: "", decklinkOutput: "pretend-3", decklinkName: "DeckLink Duo (3)",
                                                    decklinkFormat: "1080p59.94", decklinkAlpha: "none" })
                return 1800
            },
            () => {
                check("(the first audience screen, combined, each of its two outputs going out through a card output)", whole().columns === 2
                      && sender(0) !== null && sender(1) !== null && sender(0).sending && sender(1).sending,
                      JSON.stringify(whole().parts.map(part => [part.output, part.decklinkName, part.decklinkFormat])))
                check("by Automatic, the two are drawn by the frames of one of themselves: the one whose frames begin first",
                      DeckLink.clockSource === "" && sender(0).clock === "DeckLink Duo (1)" && sender(1).clock === "DeckLink Duo (1)"
                      && sender(0).clockShared && sender(1).clockShared,
                      JSON.stringify([sender(0).clock, sender(1).clock, sender(0).clockShared, sender(1).clockShared]))
                check("and how far apart their frames begin is known: three milliseconds, for the two that are pretended",
                      Math.abs(sender(0).apart - 3) < 0.2 && Math.abs(sender(1).apart - 3) < 0.2, sender(0).apart + " / " + sender(1).apart)
                selectMediaTransition("Cut")
                selectTransition("Cut")
                video()
                return 3000
            },
            () => {
                forget()
                return 20000
            },
            () => {
                const got = seam(kept.period)
                check("(a video of sixty frames a second, each another grey, is going by on both outputs)", got.passes > 600 && got.changes > 600,
                      JSON.stringify(got))
                check("through a video, the two outputs are handed the same frame of it in every pass: never apart where they meet",
                      got.apart === 0, JSON.stringify(got))
                // (Three milliseconds apart in their frames, and not the rest of a frame, fourteen. Each is handed its
                // frame by a thread of its own, and on a busy computer one of the two is now and then a millisecond or two
                // after the other: seen up to 5.3 on the laptop this is made on.)
                check("and are handed it between the same two frames of both: three milliseconds apart in their frames, or little more, "
                      + "in every pass", got.both > 600 && got.handedApart > 2.5 && got.handedApart < 8, JSON.stringify(got))
                check("never within a millisecond of where either's frames begin", got.close === 0, JSON.stringify(got))
                settingsOpen = true
                Lib.find(contentItem, item => item.section !== undefined && item.sections !== undefined).section = "screens"
                return 800
            },
            () => {
                const said = [statusOf(0), statusOf(1)]
                check("the settings say so beside each output: drawn in time with that one's frames, as the screen's other output is, and "
                      + "how far apart their frames begin",
                      said.every(text => text.includes("Drawn in time with the frames of DeckLink Duo (1), as this screen's other output is")
                                         && /their frames begin 3\.\d ms apart/.test(text)), said.join(" | "))
                const inSettings = name => Lib.find(named("screensSettings"), item => String(item.objectName) === name)
                check("and under the Clock Source, that such outputs are drawn by one of themselves whatever it is set to",
                      inSettings("clockSourceStatus").text.includes("drawn in time with the frames of one of themselves"),
                      inSettings("clockSourceStatus").text)
                const lines = testInput.readText(Log.path).split("\n").filter(line => line.includes("the outputs of one screen"))
                check("and the log says it once: which outputs, whose frames they are drawn by, and how far apart their frames begin",
                      lines.length === 1 && lines[0].includes("\"DeckLink Duo (1)\" and \"DeckLink Duo (3)\"")
                      && lines[0].includes("by the frames of \"DeckLink Duo (1)\"") && /begin 3\.\d ms apart/.test(lines[0]), lines.join(" | "))
                settingsOpen = false
                // The two outputs the other way round: the left through the one whose frames begin later
                Screens.setPartOutput(kept.id, 0, { decklinkOutput: "pretend-3", decklinkName: "DeckLink Duo (3)" })
                Screens.setPartOutput(kept.id, 1, { decklinkOutput: "pretend-1", decklinkName: "DeckLink Duo (1)" })
                return 3000
            },
            () => {
                check("the other way round, they are still drawn by the frames of the one whose frames begin first",
                      sender(0).sending && sender(1).sending && sender(0).clock === "DeckLink Duo (1)" && sender(1).clock === "DeckLink Duo (1)"
                      && Math.abs(sender(0).apart - 3) < 0.2,
                      JSON.stringify([sender(0).sending, sender(1).sending, sender(0).clock, sender(1).clock, sender(0).apart]))
                forget()
                return 20000
            },
            () => {
                const got = seam(kept.period)
                check("and through the video are never apart, and handed their frames between the same two of both",
                      got.passes > 600 && got.changes > 600 && got.apart === 0 && got.both > 600 && got.handedApart > 2.5
                      && got.handedApart < 8 && got.close === 0, JSON.stringify(got))
                clearMedia()
                return 1000
            },
            () => {
                selectMediaTransition("Dissolve")
                mediaTransitionDuration = 1.5
                picture("Dark.png")
                return 2200
            },
            () => {
                forget()
                picture("Light.png")
                return 2200
            },
            () => {
                picture("Dark.png")
                return 2200
            },
            () => {
                picture("Light.png")
                return 2200
            },
            () => {
                const got = seam(kept.period)
                check("through dissolves between a dark picture and a light one, they are at the same point of it in every pass",
                      got.passes > 150 && got.changes > 100 && got.apart === 0, JSON.stringify(got))
                selectMediaTransition("Cut")
                forget()
                kept.cuts = 0
                return 100
            },
        ]
        // Twenty cuts between the two pictures, a fifth of a second apart
        for (let i = 0; i < 20; ++i) {
            steps.push(() => {
                picture(kept.cuts++ % 2 === 0 ? "Dark.png" : "Light.png")
                return 200
            })
        }
        steps.push(
            () => {
                const got = seam(kept.period)
                check("a cut from one picture to the other is in the same pass on both", got.changes >= 20 && got.apart === 0,
                      JSON.stringify(got))
                clearMedia()
                openEntry(entry("Bars"))
                return 900
            },
            () => {
                goLive(0)
                return 800
            },
            () => {
                forget()
                kept.cuts = 0
                return 100
            })
        // Twenty cuts between slides, each a bar of another colour across the whole slide
        for (let i = 0; i < 20; ++i) {
            steps.push(() => {
                goLive(++kept.cuts % 3)
                return 200
            })
        }
        steps.push(
            () => {
                const got = seam(kept.period)
                check("a cut from one slide to another is in the same pass on both", got.changes >= 20 && got.apart === 0,
                      JSON.stringify(got))
                selectTransition("Dissolve")
                transitionDuration = 1
                forget()
                goLive(0)
                return 1500
            },
            () => {
                goLive(1)
                return 1500
            },
            () => {
                goLive(2)
                return 1500
            },
            () => {
                const got = seam(kept.period)
                check("and through dissolves between slides they are at the same point of it in every pass", got.passes > 100 && got.changes > 60
                      && got.apart === 0, JSON.stringify(got))
                clearSlide()
                // Another audience screen, going out through a card at their rate. (Through one of the same outputs:
                // the card that is pretended lets a second screen out through it, which a real one would not.)
                Screens.add("audience")
                return 600
            },
            () => {
                kept.other = Screens.audience[1].id
                Screens.setOutput(kept.other, { output: "decklink", display: "", decklinkOutput: "pretend-1", decklinkName: "DeckLink Duo (1)",
                                                decklinkFormat: "1080p59.94", decklinkAlpha: "none" })
                return 1800
            },
            () => {
                const other = senders[kept.other] ?? null
                check("by Automatic, another screen going out through a card at their rate is drawn by the same frames as they are",
                      other !== null && other.sending && other.clock === "DeckLink Duo (1)" && !other.clockShared && sender(0).clockShared,
                      other ? JSON.stringify([other.sending, other.clock, other.clockShared]) : "none")
                selectMediaTransition("Dissolve")
                mediaTransitionDuration = 1.5
                picture("Dark.png")
                return 2200
            },
            () => {
                forget()
                testInput.deckLinkTrail(senders[kept.other])
                picture("Light.png")
                return 2200
            },
            () => {
                const theirs = testInput.deckLinkTrail(sender(0)).map(frame => frame[0])
                const its = testInput.deckLinkTrail(senders[kept.other]).map(frame => frame[0])
                const alone = theirs.filter(pass => !its.includes(pass)).length + its.filter(pass => !theirs.includes(pass)).length
                check("and in the same passes, through a dissolve: one pass of drawing for them all", theirs.length > 60 && alone === 0,
                      theirs.length + " and " + its.length + " passes, " + alone + " of them not both's")
                clearMedia()
                Screens.setOutput(kept.other, { output: "none" })
                return 800
            },
            () => {
                const bad = testInput.readText(Log.path).split("\n").filter(line => /PROBLEM|WARNING|ERROR/.test(line) && !line.includes("qt.qpa.theme"))
                check("nothing went wrong on the way", bad.length === 0, bad.slice(0, 3).join(" | "))
            })
        next()
    }
}
