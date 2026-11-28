import QtQuick
import SimplePresenterApp
import "lib.js" as Lib

// ProPresenter's Capture (src/capture.h): a screen recorded as a file, sent to a server, or both. The Live button and
// the Capture Settings window, with ProPresenter's rows for a file and for a stream, a key shown as dots, a preset saved
// and chosen; a capture to a file, of a picture of four colours, looked at as it is handed to the encoder (each colour
// where it is, the right way up) and, afterwards by run.py, in the file itself; the Live button green with the time, its
// menu as ProPresenter's, the settings held while it runs; a video whose flashes and beeps come together captured, for
// run.py to measure how far apart they are in the file; an encoder that cannot keep up, which is "caution" and yellow; a
// stream to a server on this computer that goes away and comes back (run.py's: FFmpeg, listening), red while it is gone
// and green again, with a copy saved; ProPresenter's API for all of it; a file made by the processor's own encoder; a
// slide's Capture actions, which start it as a preset has it and stop it; a stage screen as the source; and a capture
// left running when the app is closed, whose file run.py finds whole. The stream's key is never in the log.
QtObject {
    id: t

//COMMON
    readonly property string media: "@WORKSPACES@".replace(/WorkSpaces$/, "media")
    readonly property string made: "@WORKSPACES@".replace(/WorkSpaces$/, "captures")
    readonly property int port: 50123
    readonly property string key: "sekret-key-123"

    function inWindow(name) {
        return Lib.find(testInput.windowContent("captureWindow"), item => item.objectName === name)
    }

    function clickIn(item) {
        const p = item.mapToItem(null, item.width / 2, item.height / 2)
        testInput.mouseIn("captureWindow", 0, p.x, p.y)
        testInput.mouseIn("captureWindow", 2, p.x, p.y)
    }

    // The names down the left of the Capture Settings window that are showing, in their order
    function rows() {
        return Lib.findAll(testInput.windowContent("captureWindow"), item => item.text !== undefined && item.horizontalAlignment === Text.AlignRight
                           && item.width === 138 && item.visible && item.parent.visible).map(item => item.text).join(" ")
    }

    function rgb(text) {
        const colour = String(text)
        return [parseInt(colour.substr(colour.length - 6, 2), 16), parseInt(colour.substr(colour.length - 4, 2), 16), parseInt(colour.substr(colour.length - 2, 2), 16)]
    }

    function near(text, wanted, by) {
        const got = rgb(text)
        return Math.abs(got[0] - wanted[0]) <= by && Math.abs(got[1] - wanted[1]) <= by && Math.abs(got[2] - wanted[2]) <= by
    }

    // The colour of the Live button's picture, at the dot in the middle of its rings
    // (the picture is over the caption: see ToolbarIcon)
    function liveColour() {
        const button = named("liveButton")
        const p = button.mapToItem(null, button.width / 2, 12)
        return testInput.windowPixel(p.x, p.y)
    }

    // What the Live button says under its picture, as it is drawn
    function liveText() {
        return Lib.find(named("liveButton"), item => item.objectName === "caption").text
    }

    // The colour that caption is drawn in
    function liveTextColour() {
        return String(Lib.find(named("liveButton"), item => item.objectName === "caption").color)
    }

    function show(name, video) {
        // (A video as a foreground with a volume, which is what plays with its sound)
        Show.showMedia({ name: name, path: media + "/" + name, source: "file://" + media + "/" + name, video: video === true, foreground: video === true,
                         volume: video === true ? 1 : 0 })
    }

    function logged(pattern) {
        return testInput.readText(Log.path).split("\n").filter(line => pattern.test(line))
    }

    function hover(label) {
        const row = menuRow(label)
        testInput.mouse(4, row.x, row.y)
    }

    function notes() {
        return menu.shown.filter(row => row.note !== undefined).map(row => row.note)
    }

    // A request as a client writes it, and what came back
    function send(method, path, body) {
        let text = method + " " + path + " HTTP/1.1\r\nHost: 127.0.0.1:" + port + "\r\n"
        if (body !== undefined)
            text += "Content-Type: application/json\r\nContent-Length: " + body.length + "\r\n"
        return testInput.httpSend(port, text + "\r\n" + (body ?? ""))
    }

    function response(id) {
        const raw = testInput.httpReceived(id)
        const end = raw.indexOf("\r\n\r\n")
        if (end < 0)
            return { status: 0, body: "" }
        return { status: Number(raw.slice(0, end).split("\r\n")[0].split(" ")[1]), body: raw.slice(end + 4) }
    }

    function json(id) {
        try {
            return JSON.parse(response(id).body)
        } catch (error) {
            return null
        }
    }

    function run() {
        const serverPort = Number(testInput.readText(made + "/port.txt"))
        const address = "rtmp://127.0.0.1:" + serverPort + "/live"
        steps = [
            // ---- Before anything: the button, and the window as ProPresenter has it for a file
            () => {
                check("a workspace that has never had a capture set starts as ProPresenter does: to a file, H.264, 1920 by 1080 at 60",
                      Capture.settings.destination === "disk" && Capture.settings.encoding === "1080p60 (10 Mbps)" && Capture.settings.codecName === "H.264"
                      && Capture.settings.folderName === "Videos" && Capture.state === "inactive" && !Capture.busy && !Capture.drawing, JSON.stringify(Capture.settings))
                check("its source is the first audience screen", Capture.source.id === Screens.audience[0].id && Capture.source.kind === "audience", JSON.stringify(Capture.source))
                check("with no capture, the toolbar has a button that says Live, and nothing is drawn for one", liveText() === "Live" && captureDrawn === null
                      && captureKey === "" && !near(liveColour(), [39, 168, 68], 40), liveText() + " " + liveColour())
                // (Where ProPresenter's toolbar has it, with ProPresenter's picture of a capture, in the ink the other buttons are drawn in)
                const live = named("liveButton")
                const picture = Lib.find(live, item => item.name === "Capture" && item.visible)
                check("it is after the look and before the switches for the output and the stage, a button as the others are, with ProPresenter's picture",
                      live.parent === named("looksButton").parent && live.parent === named("outputToggles").parent
                      && named("looksButton").x + named("looksButton").width <= live.x && live.x + live.width <= named("outputToggles").x
                      && live.height === named("looksButton").height && picture !== null && picture.status === Image.Ready
                      && near(liveColour(), [230, 230, 230], 10) && near(liveTextColour(), [201, 203, 208], 2),
                      [named("looksButton").x, live.x, named("outputToggles").x].join(" ") + " " + liveColour() + " " + liveTextColour())
                testInput.grab("0-live-button")
                named("liveButton").clicked()
                return 900
            },
            () => {
                check("clicked, it opens the Capture Settings window", captureOpen && testInput.windowContent("captureWindow") !== null)
                check("which for a file has ProPresenter's rows, and Start Capture", rows() === "Preset: Source: Destination: Save To: Codec: Resolution: Frame Rate: Audio:"
                      && inWindow("captureStartStop").words === "Start Capture", rows() + " / " + inWindow("captureStartStop").words)
                check("the frame rates are ProPresenter's seven, and the codecs those the app makes", inWindow("captureRate").model.join(",") === "24 fps,25 fps,29.97 fps,30 fps,50 fps,59.94 fps,60 fps"
                      && inWindow("captureCodec").model.join(",") === "H.264,H.265,H.264 (Software),H.265 (Software)",
                      inWindow("captureRate").model.join(",") + " / " + inWindow("captureCodec").model.join(","))
                testInput.grabIn("captureWindow", "1-capture-window-file")
                // ---- For a stream
                inWindow("captureDestination").activated(1)
                return 500
            },
            () => {
                check("for a stream it has ProPresenter's rows, and Start Stream", rows() === "Preset: Source: Destination: Address: Key: Encoding: Save Local Copy: Graphics Card: Audio:"
                      && inWindow("captureStartStop").words === "Start Stream" && Capture.settings.destination === "rtmp",
                      rows() + " / " + inWindow("captureStartStop").words)
                check("the Encodings are a size, a rate and megabits a second each, ProPresenter's own first", inWindow("captureEncoding").model.join(", ")
                      === "1080p60 (10 Mbps), 1080p30 (6 Mbps), 720p60 (6 Mbps), 720p30 (4 Mbps)", inWindow("captureEncoding").model.join(", "))
                clickIn(inWindow("captureStartStop"))
                return 500
            },
            () => {
                check("a stream with no address is not started, and the window says why", Capture.state === "inactive" && !Capture.busy
                      && inWindow("captureProblem").visible && /no address/.test(inWindow("captureProblem").text), inWindow("captureProblem").text)
                // (Written into the fields and left, as typing and going on to the next field does: the made-up keyboard
                // types into the operator window)
                inWindow("captureAddress").text = address
                inWindow("captureAddress").editingFinished()
                inWindow("captureKey").text = key
                inWindow("captureKey").editingFinished()
                return 400
            },
            () => {
                const field = inWindow("captureKey")
                check("the address and the key put in are the capture's", Capture.settings.address === address && Capture.settings.key === key,
                      Capture.settings.address + " " + Capture.settings.key.length)
                check("the key is shown as dots when it is not being typed", field.echoMode === TextInput.Password
                      && !field.displayText.includes("sekret") && field.displayText.length === key.length, field.displayText.length + " " + field.echoMode)
                inWindow("captureEncoding").activated(3)
                testInput.grabIn("captureWindow", "2-capture-window-stream")
                return 400
            },
            () => {
                check("an Encoding chosen sets the size, the rate and the bits a second together", Capture.settings.width === 1280 && Capture.settings.height === 720
                      && Capture.settings.rateName === "30" && Capture.settings.videoBitrate === 4000000, JSON.stringify(Capture.settings))
                // ---- A preset
                const presets = inWindow("capturePreset")
                check("the Preset is ProPresenter's No Preset, with Save As under it", presets.model.join(", ") === "No Preset, Save As…" && presets.currentIndex === 0,
                      presets.model.join(", "))
                presets.activated(1)
                return 400
            },
            () => {
                check("Save As asks for a name", inWindow("capturePresetName").visible && rows().startsWith("Preset: Save As: Source:"), rows())
                inWindow("capturePresetName").text = "Stream small"
                clickIn(inWindow("capturePresetSave"))
                return 500
            },
            () => {
                const presets = inWindow("capturePreset")
                kept.preset = Capture.presets[0] ? Capture.presets[0].id : ""
                check("saved, it is a preset, the one that is active, and can be removed", Capture.presets.length === 1 && Capture.presets[0].name === "Stream small"
                      && Capture.activePreset === kept.preset && presets.currentIndex === 1
                      && presets.model.join(", ") === "No Preset, Stream small, Save As…, Remove “Stream small”", presets.model.join(", "))
                inWindow("captureDestination").activated(0)
                return 400
            },
            () => {
                check("a setting changed, it is No Preset again, and the preset is as it was saved", Capture.activePreset === "" && Capture.presets.length === 1
                      && inWindow("capturePreset").currentIndex === 0 && Capture.settings.destination === "disk" && Capture.settings.address === "",
                      Capture.activePreset + " " + JSON.stringify(Capture.settings))
                inWindow("captureDestination").activated(1)
                return 400
            },
            () => {
                check("changed back to a stream while the app runs, the address and key that were typed are there again", Capture.settings.address === address
                      && Capture.settings.key === key, Capture.settings.address)
                inWindow("capturePreset").activated(1)
                return 400
            },
            () => {
                check("the preset chosen, its settings are the settings", Capture.activePreset === kept.preset && Capture.settings.destination === "rtmp"
                      && Capture.settings.encoding === "720p30 (4 Mbps)" && Capture.settings.address === address, JSON.stringify(Capture.settings))

                // ---- A capture to a file
                kept.error = Capture.set({ destination: "disk", folderKind: "other", folderPath: made + "/disk", codec: 1, width: 1280, height: 720, rate: 4 })
                check("set to a file in a folder of the test's own", kept.error === "" && Capture.settings.folderPath === made + "/disk"
                      && inWindow("captureSaveTo").model.join(", ") === "Desktop, Documents, Videos, disk, Other…" && inWindow("captureSaveTo").currentIndex === 3,
                      kept.error + " " + inWindow("captureSaveTo").model.join(", "))
                show("Quarters.png")
                return 900
            },
            () => {
                clickIn(inWindow("captureStartStop"))
                return 400
            },
            () => {
                check("Start Capture starts it: a screen is drawn for it, under a key of its own among the scenes", Capture.busy && Capture.drawing
                      && captureDrawn !== null && captureKey === Screens.audience[0].id + "/capture" && scenes[captureKey] !== undefined
                      && captureDrawn.width === 1280 && captureDrawn.height === 720, Capture.state + " " + captureKey)
                if (captureDrawn)
                    captureDrawn.keeping = true
                return 2600
            },
            () => {
                check("it is active, and pictures are going to the encoder", Capture.state === "active" && Capture.frames > 40 && Capture.dropped === 0
                      && /captures\/disk\/Capture .*\.mp4$/.test(Capture.file) && testInput.exists(Capture.file),
                      Capture.state + " " + Capture.frames + " " + Capture.dropped + " " + Capture.file + " " + Capture.problem)
                kept.diskFile = Capture.file
                const at = [[0.25, 0.25], [0.75, 0.25], [0.25, 0.75], [0.75, 0.75]].map(p => testInput.capturePixel(captureDrawn, p[0], p[1]))
                check("what is handed to the encoder is the screen, the right way up: red, green, blue and white, each in its quarter",
                      near(at[0], [255, 0, 0], 12) && near(at[1], [0, 255, 0], 12) && near(at[2], [0, 0, 255], 12) && near(at[3], [255, 255, 255], 12), at.join(" "))
                check("a picture that has not changed is not drawn again: the encoder is told it is the same", captureDrawn.drawn < 40 && captureDrawn.repeated > 30,
                      captureDrawn.drawn + " drawn, " + captureDrawn.repeated + " said to be the same")
                check("the Live button is green, its picture and its caption, and says how long", near(liveColour(), [39, 168, 68], 12)
                      && near(liveTextColour(), [39, 168, 68], 2) && /^0:0[2-4]$/.test(liveText()), liveColour() + " " + liveTextColour() + " " + liveText())
                const status = inWindow("captureStatus")
                check("the window says it is recording and which encoder is making it, and its button is Stop Capture", status.visible
                      && /^0:0[2-4]   Recording\nMade by the (graphics card|processor)/.test(status.text) && inWindow("captureStartStop").words === "Stop Capture",
                      status.text.replace("\n", " / "))
                kept.error = Capture.set({ rate: 7 })
                check("how it is set cannot be changed while it runs", /capture is running/.test(kept.error) && Capture.settings.rateName === "30"
                      && inWindow("captureRate").enabled === false && inWindow("captureDestination").enabled === false, kept.error)
                kept.error = Capture.toggleSoundRoute(1, 0)
                check("but where the sound goes can", kept.error === "" && Capture.soundRoutesOwn && JSON.stringify(Capture.soundRoutes) === "[[0],[0,1]]",
                      kept.error + " " + JSON.stringify(Capture.soundRoutes))
                Capture.autoSound()
                named("liveButton").clicked()
                return 500
            },
            () => {
                check("the Live button's menu is ProPresenter's: how it is going, where to, what is dropped, the bits a second, and Stop Capture",
                      labels() === "[Status], (note), [Disk], (note), (note), (note), --, Stop Capture, Capture Settings…" && notes()[0] === "Active"
                      && /^Capture .*\.mp4$/.test(notes()[1]) && notes()[2] === "Drop: 0% (0)" && /^Bitrate: \d+\.\dMbps$/.test(notes()[3]),
                      labels() + " / " + notes().join(" | "))
                click(menuRow("Stop Capture"))
                return 1500
            },
            () => {
                check("Stop Capture stops it: nothing is drawn for it any more, and the button says Live again", Capture.state === "inactive" && !Capture.busy
                      && !Capture.drawing && captureDrawn === null && captureKey === "" && liveText() === "Live" && !near(liveColour(), [39, 168, 68], 40),
                      Capture.state + " " + liveText())
                check("the log says what was captured, to where, and how it ended",
                      logged(/capturing the screen "Audience" to the file .*captures\/disk\/Capture .*: 1280 x 720 at 30 frames a second/).length === 1
                      && logged(/the capture is over after 0:00:0\d: \d+ pictures, 0 let go of, a file of \d/).length === 1,
                      logged(/\[capture\]|capture:/).slice(-4).join(" | "))
                check("a graphics card's encoder was tried in a process of its own before it was used", logged(/tried the graphics card.*: /).length >= 1,
                      logged(/tried the/).join(" | "))

                // ---- Sound and picture together: a video that flashes and beeps at once
                // (At sixty frames a second, to see to a sixtieth of a second when each flash comes)
                Capture.set({ folderPath: made + "/sync", folderKind: "other", rate: 7 })
                show("Flash.mp4", true)
                return 2500
            },
            () => {
                check("(the video is playing)", player() !== null && player().playbackState === 1, player() ? player().playbackState : "none")
                startCapture("the test")
                return 7000
            },
            () => {
                check("captured for seven seconds with its sound", Capture.state === "active" && Capture.dropped === 0, Capture.state + " " + Capture.dropped)
                stopCapture("the test")
                return 1500
            },
            // ---- An encoder that cannot keep up
            () => {
                Show.clearMedia()
                show("Quarters.png")
                Capture.set({ folderPath: made + "/slow", folderKind: "other", rate: 4 })
                Capture.testHoldUp = 150
                startCapture("the test")
                return 3500
            },
            () => {
                check("an encoder that cannot keep up lets pictures go: caution, and the Live button is yellow", Capture.state === "caution" && Capture.dropped > 5
                      && /^Dropping frames \(\d+ so far\)$/.test(Capture.statusText) && near(liveColour(), [217, 165, 20], 14) && Capture.dropShare > 0.2,
                      Capture.state + " " + Capture.dropped + " " + Capture.statusText + " " + liveColour())
                Capture.testHoldUp = 0
                stopCapture("the test")
                return 2000
            },

            // ---- A stream, started by ProPresenter's API, to a server that goes away and comes back
            () => {
                networkPort = t.port
                networkEnabled = true
                Capture.choosePreset(kept.preset)
                kept.error = Capture.set({ saveLocal: true, folderKind: "other", folderPath: made + "/stream" })
                check("the preset again, with a copy saved", kept.error === "" && Capture.settings.destination === "rtmp" && Capture.settings.saveLocal, kept.error)
                // (This app's own: the graphics card's encoder for a stream even where it cannot hold the bitrate)
                kept.before = Capture.cardAtQuality
                inWindow("captureCardAtQuality").toggled(true)
                check("a stream is not made by the graphics card at a quality until this computer is set to let it", kept.before === false
                      && Capture.cardAtQuality === true && inWindow("captureCardAtQuality").checked, kept.before + " " + Capture.cardAtQuality)
                return 600
            },
            () => {
                kept.a = send("GET", "/v1/capture/status")
                kept.b = send("GET", "/v1/capture/settings")
                kept.c = send("GET", "/v1/capture/encodings/rtmp")
                kept.d = send("GET", "/v1/capture/encodings/disk")
                kept.e = send("GET", "/v1/capture/encodings/resi")
                kept.f = send("GET", "/v1/capture/encodings/tape")
                kept.g = send("GET", "/v1/capture/rewind")
                return 500
            },
            () => {
                const status = json(kept.a)
                const settings = json(kept.b)
                check("the API says it is inactive", response(kept.a).status === 200 && status.status === "inactive" && status.capture_time === "0:00:00"
                      && status.status_text === "", response(kept.a).body)
                check("and how it is set, in ProPresenter's shape", settings !== null && settings.source === Screens.audience[0].id
                      && JSON.stringify(settings.audio_routing) === "[[0],[1]]" && settings.disk === undefined && settings.rtmp.server === address
                      && settings.rtmp.key === key && settings.rtmp.encoding === "h_264" && settings.rtmp.save_local === true
                      && settings.rtmp.file_location === made + "/stream", response(kept.b).body.replace(key, "(the key)"))
                check("and the codecs that can be chosen for each kind of destination, by the API's names for them",
                      JSON.stringify(json(kept.c)) === '["h_264","h_264_software","automatic"]'
                      && JSON.stringify(json(kept.d)) === '["h_264","h_265","h_264_software","h_265_software","automatic"]' && JSON.stringify(json(kept.e)) === "[]"
                      && response(kept.f).status === 404 && response(kept.g).status === 404,
                      [response(kept.c).body, response(kept.d).body, response(kept.e).body, response(kept.f).status, response(kept.g).status].join(" ").replace(/\s+/g, " "))
                kept.start = send("GET", "/v1/capture/start")
                return 2500
            },
            () => {
                kept.a = send("GET", "/v1/capture/status")
                kept.b = send("PUT", "/v1/capture/settings", JSON.stringify({ disk: { frame_rate: 25 } }))
                return 500
            },
            () => {
                const status = json(kept.a)
                check("started through the API, it is streaming to the server: active, green", response(kept.start).status === 204 && Capture.state === "active"
                      && status.status === "active" && /^0:00:0[1-4]$/.test(status.capture_time) && status.status_text === "Streaming to rtmp://127.0.0.1"
                      && near(liveColour(), [39, 168, 68], 12), response(kept.a).body + " " + Capture.state + " " + Capture.statusText + " " + liveColour())
                check("and its settings cannot be changed through the API either", response(kept.b).status === 400 && Capture.settings.destination === "rtmp",
                      response(kept.b).status)
                check("set to let it, the graphics card's encoder at a quality is among those tried for the stream, and the window says which is making it",
                      (Capture.madeBy === "the graphics card (VA-API)" || logged(/tried the graphics card, at a quality \(VA-API\): /).length >= 2)
                      && /^Made by the (graphics card|processor)/.test(inWindow("captureStatus").text.split("\n")[1]),
                      Capture.madeBy + " / " + logged(/tried the/).length + " tries")
                kept.streamFile = Capture.file
                kept.seen = []
                return 300
            },
            // (The server takes three seconds of it and goes; another is there two seconds later. Watched for twelve.)
            ...Array.from({ length: 24 }, () => () => {
                if (kept.seen[kept.seen.length - 1] !== Capture.state)
                    kept.seen.push(Capture.state)
                if (Capture.state === "error") {
                    kept.lostText = Capture.statusText
                    kept.lostColour = liveColour()
                }
                return 500
            }),
            () => {
                check("the server gone, it says so and goes on trying, red; the server back, it is active again", kept.seen.join(" ") === "active error active"
                      && /^Not reaching rtmp:\/\/127\.0\.0\.1 \(.+\): trying again$/.test(kept.lostText) && near(kept.lostColour, [208, 57, 43], 14)
                      && near(liveColour(), [39, 168, 68], 12), kept.seen.join(" ") + " / " + kept.lostText + " / " + kept.lostColour)
                check("and the copy went on being saved all the while", Capture.dropped === 0 && testInput.exists(kept.streamFile), Capture.dropped + " " + kept.streamFile)
                named("liveButton").clicked()
                return 500
            },
            () => {
                check("the menu has the server's address, and the copy", labels() === "[Status], (note), [RTMP], (note), (note), (note), (note), --, Stop Capture, Capture Settings…"
                      && notes()[1] === address && /^Copy: Capture .*\.mp4$/.test(notes()[2]), labels() + " / " + notes().join(" | "))
                testInput.key(Qt.Key_Escape)
                kept.stop = send("GET", "/v1/capture/stop")
                return 2500
            },
            () => {
                check("stopped through the API", response(kept.stop).status === 204 && Capture.state === "inactive", response(kept.stop).status + " " + Capture.state)
                check("the log says the connection was lost and made again, by the server's name alone",
                      logged(/The capture is not reaching rtmp:\/\/127\.0\.0\.1 \(.+\): it goes on trying/).length >= 1
                      && logged(/the capture is connected to rtmp:\/\/127\.0\.0\.1$/).length >= 1, logged(/not reaching|connected to/).join(" | "))

                // ---- Set through the API: a stream's codec, which the API calls its encoding
                kept.a = send("PUT", "/v1/capture/settings", JSON.stringify({ rtmp: { encoding: "automatic" } }))
                kept.b = send("PUT", "/v1/capture/settings", JSON.stringify({ rtmp: { encoding: "h_265" } }))
                kept.c = send("PUT", "/v1/capture/settings", JSON.stringify({ rtmp: { encoding: "720p30 (4 Mbps)" } }))
                return 600
            },
            () => {
                check("a stream's encoding is set by the API's name for a codec; one the app does not make for a stream, and a size and bitrate, are refused",
                      response(kept.a).status === 204 && Capture.settings.destination === "rtmp" && Capture.settings.codecApi === "automatic"
                      && Capture.settings.encoding === "720p30 (4 Mbps)" && response(kept.b).status === 400 && response(kept.c).status === 400,
                      [response(kept.a).status, response(kept.b).status, response(kept.c).status].join(" ") + " " + Capture.settings.codecApi + " " + Capture.settings.encoding)

                // ---- and a file, made by the processor's own encoder
                kept.a = send("PUT", "/v1/capture/settings", JSON.stringify({ source: "Audience", audio_routing: [[0, 1], [1]], disk: {
                    file_location: made + "/api", codec: "h_264_software", resolution: { width: 640, height: 360 }, frame_rate: 25 } }))
                kept.b = send("PUT", "/v1/capture/settings", JSON.stringify({ disk: { codec: "prores_422" } }))
                kept.e = send("PUT", "/v1/capture/settings", JSON.stringify({ disk: { codec: "H.264" } }))
                kept.c = send("PUT", "/v1/capture/settings", JSON.stringify({ source: "No Such Screen" }))
                kept.d = send("PUT", "/v1/capture/settings", "not JSON")
                return 600
            },
            () => {
                check("set through the API: to a file, by the processor, 640 by 360 at 25, and the sound's routing", response(kept.a).status === 204
                      && Capture.settings.destination === "disk" && Capture.settings.codecName === "H.264 (Software)" && Capture.settings.width === 640
                      && Capture.settings.height === 360 && Capture.settings.rateName === "25" && Capture.settings.folderPath === made + "/api"
                      && JSON.stringify(Capture.soundRoutes) === "[[0],[0,1]]" && Capture.activePreset === "",
                      response(kept.a).status + " " + JSON.stringify(Capture.settings) + JSON.stringify(Capture.soundRoutes))
                check("what the app cannot make, a codec by the window's name for it, a screen it has not, and what is not JSON are refused",
                      response(kept.b).status === 400 && response(kept.e).status === 400 && response(kept.c).status === 400
                      && response(kept.d).status === 400 && Capture.settings.codecName === "H.264 (Software)",
                      [response(kept.b).status, response(kept.e).status, response(kept.c).status, response(kept.d).status].join(" "))
                check("the window follows", rows() === "Preset: Source: Destination: Save To: Codec: Resolution: Frame Rate: Audio:"
                      && inWindow("captureCodec").currentIndex === 2 && inWindow("captureResolution").currentIndex === 2 && inWindow("captureWidth").visible
                      && inWindow("captureRate").currentIndex === 1, rows() + " " + inWindow("captureResolution").currentIndex)
                clickIn(inWindow("captureRoutingButton"))
                return 500
            },
            () => {
                const cell = (channel, to) => inWindow("captureRoute:" + channel + ":" + to)
                check("Routing shows which of the app's channels go to the capture's left and right", cell(0, 0).on && !cell(0, 1).on && cell(1, 0).on && cell(1, 1).on,
                      [cell(0, 0).on, cell(0, 1).on, cell(1, 0).on, cell(1, 1).on].join(" "))
                testInput.grabIn("captureWindow", "3-capture-routing")
                clickIn(cell(1, 0))
                return 400
            },
            () => {
                check("and a cell clicked changes it", JSON.stringify(Capture.soundRoutes) === "[[0],[1]]" && Capture.soundRoutesOwn, JSON.stringify(Capture.soundRoutes))
                Capture.autoSound()
                startCapture("the test")
                return 2500
            },
            () => {
                check("the processor's own encoder makes it when that is what is asked for", Capture.state === "active" && Capture.madeBy === "the processor (x264)"
                      && Capture.frames > 30, Capture.state + " " + Capture.madeBy + " " + Capture.frames)
                stopCapture("the test")
                return 1500
            },

            // ---- A slide's Capture actions
            () => {
                kept.entry = entry("Build My Life")
                testInput.say("PRESENTATION " + kept.entry.file)
                openEntry(kept.entry)
                Capture.set({ folderPath: made + "/action", folderKind: "other" })
                return 900
            },
            () => {
                showAddActionMenu({ slide: 0 }, slideCell(0), 10, 10)
                return 300
            },
            () => {
                check("Add Action has Capture, after Communication", /Communication\(off\), Capture$/.test(labels()), labels())
                hover("Capture")
                return 500
            },
            () => {
                check("which starts the capture, as it is set or as a preset has it, or stops it", labels() === "[Capture], Start, Start: Stream small, Stop", labels())
                click(menuRow("Start"))
                return 600
            },
            () => {
                showAddActionMenu({ slide: 1 }, slideCell(1), 10, 10)
                return 300
            },
            () => {
                hover("Capture")
                return 500
            },
            () => {
                click(menuRow("Stop"))
                return 600
            },
            () => {
                const slides = catalog.open(kept.entry.file).slides
                const first = slides[0].actions.find(action => action.kind === "capture")
                const second = slides[1].actions.find(action => action.kind === "capture")
                check("the two slides have their actions, as the file has them", first !== undefined && first.stop === false && first.label === "Start Capture"
                      && first.title === "Start the capture" && first.done === true && second !== undefined && second.stop === true && second.label === "Stop Capture",
                      JSON.stringify([first, second]))
                goLive(0)
                return 2500
            },
            () => {
                check("the first slide, made live, starts the capture", Capture.state === "active" && /captures\/action\//.test(Capture.file), Capture.state + " " + Capture.file)
                goLive(1)
                return 1500
            },
            () => {
                check("and the second stops it", Capture.state === "inactive" && logged(/a capture was started, from an action/).length === 1
                      && logged(/the capture was stopped, from an action/).length === 1, Capture.state)

                // ---- A stage screen as the source
                kept.error = Capture.set({ screenId: Screens.stage[0].id, folderPath: made + "/stage", folderKind: "other" })
                startCapture("the test")
                return 2200
            },
            () => {
                check("a stage screen can be the source: its scene is drawn for the capture, under no audience key", kept.error === "" && Capture.source.kind === "stage"
                      && Capture.state === "active" && captureDrawn !== null && captureKey === "" && Capture.frames > 20,
                      kept.error + " " + Capture.state + " " + Capture.frames)
                stopCapture("the test")
                return 1500
            },

            // ---- What is never in the log, and a capture left running when the app is closed
            () => {
                const log = testInput.readText(Log.path)
                check("the stream's key is nowhere in the log", !log.includes(key) && log.includes("rtmp://127.0.0.1"), log.length)
                Capture.set({ screenId: Screens.audience[0].id, folderPath: made + "/quit", folderKind: "other" })
                startCapture("the test")
                return 2500
            },
            () => {
                check("(a capture is running as the app is closed)", Capture.state === "active" && Capture.frames > 20, Capture.state)
            }
        ]
        next()
    }
}
