# The unit tests: one small program for each part of the app that is plain rules, built
# from that part's sources alone, with nothing of the windows in it. `ctest` runs them.
find_package(Qt6 REQUIRED COMPONENTS Test)

qt_add_executable(tst_showstate
    tst_showstate.cpp
    ${PROJECT_SOURCE_DIR}/src/showstate.h
    ${PROJECT_SOURCE_DIR}/src/showstate.cpp
    ${PROJECT_SOURCE_DIR}/src/ccli.h
    ${PROJECT_SOURCE_DIR}/src/ccli.cpp
)
target_include_directories(tst_showstate PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_showstate PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME showstate COMMAND tst_showstate)

qt_add_executable(tst_screenfile
    tst_screenfile.cpp
    ${PROJECT_SOURCE_DIR}/src/screenfile.h
    ${PROJECT_SOURCE_DIR}/src/screenfile.cpp
)
target_include_directories(tst_screenfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_screenfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME screenfile COMMAND tst_screenfile)

qt_add_executable(tst_ndisetup
    tst_ndisetup.cpp
    ${PROJECT_SOURCE_DIR}/src/ndisetup.h
    ${PROJECT_SOURCE_DIR}/src/ndisetup.cpp
)
target_include_directories(tst_ndisetup PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_ndisetup PRIVATE Qt6::Core Qt6::Test)
add_test(NAME ndisetup COMMAND tst_ndisetup)

qt_add_executable(tst_searchindex
    tst_searchindex.cpp
    ${PROJECT_SOURCE_DIR}/src/searchindex.h
    ${PROJECT_SOURCE_DIR}/src/searchindex.cpp
)
target_include_directories(tst_searchindex PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_searchindex PRIVATE Qt6::Core Qt6::Test)
add_test(NAME searchindex COMMAND tst_searchindex)

qt_add_executable(tst_lookfile
    tst_lookfile.cpp
    ${PROJECT_SOURCE_DIR}/src/lookfile.h
    ${PROJECT_SOURCE_DIR}/src/lookfile.cpp
)
target_include_directories(tst_lookfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_lookfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME lookfile COMMAND tst_lookfile)

qt_add_executable(tst_maskfile
    tst_maskfile.cpp
    ${PROJECT_SOURCE_DIR}/src/maskfile.h
    ${PROJECT_SOURCE_DIR}/src/maskfile.cpp
)
target_include_directories(tst_maskfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_maskfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME maskfile COMMAND tst_maskfile)

qt_add_executable(tst_thememath
    tst_thememath.cpp
    ${PROJECT_SOURCE_DIR}/src/thememath.h
    ${PROJECT_SOURCE_DIR}/src/thememath.cpp
)
target_include_directories(tst_thememath PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_thememath PRIVATE Qt6::Core Qt6::Test)
add_test(NAME thememath COMMAND tst_thememath)

qt_add_executable(tst_chords
    tst_chords.cpp
    ${PROJECT_SOURCE_DIR}/src/chords.h
    ${PROJECT_SOURCE_DIR}/src/chords.cpp
)
target_include_directories(tst_chords PRIVATE ${PROJECT_SOURCE_DIR}/src)
# (Sharps and flats drawn as signs are held to cases kept in tests/unit/data.)
target_compile_definitions(tst_chords PRIVATE VECTORS="${CMAKE_CURRENT_SOURCE_DIR}/data")
target_link_libraries(tst_chords PRIVATE Qt6::Core Qt6::Test)
add_test(NAME chords COMMAND tst_chords)

qt_add_executable(tst_sheethints
    tst_sheethints.cpp
    ${PROJECT_SOURCE_DIR}/src/sheethints.h
    ${PROJECT_SOURCE_DIR}/src/sheethints.cpp
)
target_include_directories(tst_sheethints PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_sheethints PRIVATE Qt6::Core Qt6::Test)
add_test(NAME sheethints COMMAND tst_sheethints)

qt_add_executable(tst_decklinkformats
    tst_decklinkformats.cpp
    ${PROJECT_SOURCE_DIR}/src/decklinkformats.h
    ${PROJECT_SOURCE_DIR}/src/decklinkformats.cpp
)
target_include_directories(tst_decklinkformats PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_decklinkformats PRIVATE Qt6::Core Qt6::Test)
add_test(NAME decklinkformats COMMAND tst_decklinkformats)

qt_add_executable(tst_httpapi
    tst_httpapi.cpp
    ${PROJECT_SOURCE_DIR}/src/httpapi.h
    ${PROJECT_SOURCE_DIR}/src/httpapi.cpp
)
target_include_directories(tst_httpapi PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_httpapi PRIVATE Qt6::Core Qt6::Test)
add_test(NAME httpapi COMMAND tst_httpapi)

# The API's pages of documentation (src/httpapidoc.h). It reads the window's answerer,
# to hold what the page lists to what is answered, and the app's CMakeLists.txt, to hold
# the page's files to those the app carries.
qt_add_executable(tst_httpapidoc
    tst_httpapidoc.cpp
    ${PROJECT_SOURCE_DIR}/src/httpapidoc.h
    ${PROJECT_SOURCE_DIR}/src/httpapidoc.cpp
    ${PROJECT_SOURCE_DIR}/src/httpapi.h
    ${PROJECT_SOURCE_DIR}/src/httpapi.cpp
)
target_include_directories(tst_httpapidoc PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_compile_definitions(tst_httpapidoc PRIVATE
    HANDLER_SOURCE="${PROJECT_SOURCE_DIR}/qml/HttpApiControl.qml"
    CMAKE_LISTS="${PROJECT_SOURCE_DIR}/CMakeLists.txt")
target_link_libraries(tst_httpapidoc PRIVATE Qt6::Core Qt6::Test)
add_test(NAME httpapidoc COMMAND tst_httpapidoc)

qt_add_executable(tst_proremote
    tst_proremote.cpp
    ${PROJECT_SOURCE_DIR}/src/proremote.h
    ${PROJECT_SOURCE_DIR}/src/proremote.cpp
)
target_include_directories(tst_proremote PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_proremote PRIVATE Qt6::Core Qt6::Test OpenSSL::Crypto)
add_test(NAME proremote COMMAND tst_proremote)

qt_add_executable(tst_slidepictures
    tst_slidepictures.cpp
    ${PROJECT_SOURCE_DIR}/src/slidepictures.h
    ${PROJECT_SOURCE_DIR}/src/slidepictures.cpp
)
target_include_directories(tst_slidepictures PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_slidepictures PRIVATE Qt6::Core Qt6::Test)
add_test(NAME slidepictures COMMAND tst_slidepictures)

qt_add_executable(tst_httpapijson
    tst_httpapijson.cpp
    ${PROJECT_SOURCE_DIR}/src/httpapijson.h
    ${PROJECT_SOURCE_DIR}/src/httpapijson.cpp
)
target_include_directories(tst_httpapijson PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_httpapijson PRIVATE Qt6::Core Qt6::Gui Qt6::Test)
add_test(NAME httpapijson COMMAND tst_httpapijson)

qt_add_executable(tst_colortriggers
    tst_colortriggers.cpp
    ${PROJECT_SOURCE_DIR}/src/colortriggers.h
    ${PROJECT_SOURCE_DIR}/src/colortriggers.cpp
)
target_include_directories(tst_colortriggers PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_colortriggers PRIVATE Qt6::Core Qt6::Test)
add_test(NAME colortriggers COMMAND tst_colortriggers)

qt_add_executable(tst_linejoin
    tst_linejoin.cpp
    ${PROJECT_SOURCE_DIR}/src/linejoin.h
    ${PROJECT_SOURCE_DIR}/src/linejoin.cpp
    ${PROJECT_SOURCE_DIR}/src/richtext.h
)
target_include_directories(tst_linejoin PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_linejoin PRIVATE Qt6::Core Qt6::Gui Qt6::Test)
add_test(NAME linejoin COMMAND tst_linejoin)

qt_add_executable(tst_bible
    tst_bible.cpp
    ${PROJECT_SOURCE_DIR}/src/bible.h
    ${PROJECT_SOURCE_DIR}/src/bible.cpp
    ${PROJECT_SOURCE_DIR}/src/biblexml.h
    ${PROJECT_SOURCE_DIR}/src/biblexml.cpp
)
target_include_directories(tst_bible PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_bible PRIVATE Qt6::Core Qt6::Test)
# (The Bibles that come with the app, read where they are in the repository)
target_compile_definitions(tst_bible PRIVATE INCLUDED_BIBLES="${PROJECT_SOURCE_DIR}/bibles")
add_test(NAME bible COMMAND tst_bible)

qt_add_executable(tst_bibleflow
    tst_bibleflow.cpp
    ${PROJECT_SOURCE_DIR}/src/bible.h
    ${PROJECT_SOURCE_DIR}/src/bible.cpp
    ${PROJECT_SOURCE_DIR}/src/bibleflow.h
    ${PROJECT_SOURCE_DIR}/src/bibleflow.cpp
)
target_include_directories(tst_bibleflow PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_bibleflow PRIVATE Qt6::Core Qt6::Test)
add_test(NAME bibleflow COMMAND tst_bibleflow)

qt_add_executable(tst_apibible
    tst_apibible.cpp
    ${PROJECT_SOURCE_DIR}/src/bible.h
    ${PROJECT_SOURCE_DIR}/src/bible.cpp
    ${PROJECT_SOURCE_DIR}/src/apibible.h
    ${PROJECT_SOURCE_DIR}/src/apibible.cpp
)
target_include_directories(tst_apibible PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_apibible PRIVATE Qt6::Core Qt6::Test)
add_test(NAME apibible COMMAND tst_apibible)

qt_add_executable(tst_groupedit
    tst_groupedit.cpp
    ${PROJECT_SOURCE_DIR}/src/groupedit.h
    ${PROJECT_SOURCE_DIR}/src/groupedit.cpp
)
target_include_directories(tst_groupedit PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_groupedit PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME groupedit COMMAND tst_groupedit)

qt_add_executable(tst_arrangementedit
    tst_arrangementedit.cpp
    ${PROJECT_SOURCE_DIR}/src/arrangementedit.h
    ${PROJECT_SOURCE_DIR}/src/arrangementedit.cpp
)
target_include_directories(tst_arrangementedit PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_arrangementedit PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME arrangementedit COMMAND tst_arrangementedit)

qt_add_executable(tst_labelfile
    tst_labelfile.cpp
    ${PROJECT_SOURCE_DIR}/src/labelfile.h
    ${PROJECT_SOURCE_DIR}/src/labelfile.cpp
)
target_include_directories(tst_labelfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_labelfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME labelfile COMMAND tst_labelfile)

qt_add_executable(tst_clearfile
    tst_clearfile.cpp
    ${PROJECT_SOURCE_DIR}/src/clearfile.h
    ${PROJECT_SOURCE_DIR}/src/clearfile.cpp
)
target_include_directories(tst_clearfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_clearfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME clearfile COMMAND tst_clearfile)

qt_add_executable(tst_messagefile
    tst_messagefile.cpp
    ${PROJECT_SOURCE_DIR}/src/messagefile.h
    ${PROJECT_SOURCE_DIR}/src/messagefile.cpp
)
target_include_directories(tst_messagefile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_messagefile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME messagefile COMMAND tst_messagefile)

qt_add_executable(tst_decodingchoice
    tst_decodingchoice.cpp
    ${PROJECT_SOURCE_DIR}/src/decodingchoice.h
    ${PROJECT_SOURCE_DIR}/src/decodingchoice.cpp
)
target_include_directories(tst_decodingchoice PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_decodingchoice PRIVATE Qt6::Core Qt6::Test)
add_test(NAME decodingchoice COMMAND tst_decodingchoice)

qt_add_executable(tst_decodingguard
    tst_decodingguard.cpp
    ${PROJECT_SOURCE_DIR}/src/decodingguard.h
    ${PROJECT_SOURCE_DIR}/src/decodingguard.cpp
)
target_include_directories(tst_decodingguard PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_decodingguard PRIVATE Qt6::Core Qt6::Test)
add_test(NAME decodingguard COMMAND tst_decodingguard)

qt_add_executable(tst_elementorder
    tst_elementorder.cpp
    ${PROJECT_SOURCE_DIR}/src/elementorder.h
    ${PROJECT_SOURCE_DIR}/src/elementorder.cpp
)
target_include_directories(tst_elementorder PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_elementorder PRIVATE Qt6::Core Qt6::Test)
add_test(NAME elementorder COMMAND tst_elementorder)

# (The rules are on styled text, whose colours are the GUI library's: nothing of a
# window is made, and the fonts are never looked up.)
qt_add_executable(tst_reflow
    tst_reflow.cpp
    ${PROJECT_SOURCE_DIR}/src/reflow.h
    ${PROJECT_SOURCE_DIR}/src/reflow.cpp
    ${PROJECT_SOURCE_DIR}/src/richtext.h
    ${PROJECT_SOURCE_DIR}/src/chords.h
)
target_include_directories(tst_reflow PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_reflow PRIVATE Qt6::Core Qt6::Gui Qt6::Test)
add_test(NAME reflow COMMAND tst_reflow)

qt_add_executable(tst_slidenumber
    tst_slidenumber.cpp
    ${PROJECT_SOURCE_DIR}/src/slidenumber.h
    ${PROJECT_SOURCE_DIR}/src/slidenumber.cpp
)
target_include_directories(tst_slidenumber PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_slidenumber PRIVATE Qt6::Core Qt6::Test)
add_test(NAME slidenumber COMMAND tst_slidenumber)

# (Held to cases that are kept beside it: tests/unit/data, which the test is told of.)
qt_add_executable(tst_rtfstandins
    tst_rtfstandins.cpp
    ${PROJECT_SOURCE_DIR}/src/rtfstandins.h
    ${PROJECT_SOURCE_DIR}/src/rtfstandins.cpp
)
target_include_directories(tst_rtfstandins PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_compile_definitions(tst_rtfstandins PRIVATE VECTORS="${CMAKE_CURRENT_SOURCE_DIR}/data")
target_link_libraries(tst_rtfstandins PRIVATE Qt6::Core Qt6::Test)
add_test(NAME rtfstandins COMMAND tst_rtfstandins)

qt_add_executable(tst_audiocue
    tst_audiocue.cpp
    ${PROJECT_SOURCE_DIR}/src/audiocue.h
    ${PROJECT_SOURCE_DIR}/src/audiocue.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
)
target_include_directories(tst_audiocue PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_audiocue PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME audiocue COMMAND tst_audiocue)

qt_add_executable(tst_mediacue
    tst_mediacue.cpp
    ${PROJECT_SOURCE_DIR}/src/mediacue.h
    ${PROJECT_SOURCE_DIR}/src/mediacue.cpp
)
target_include_directories(tst_mediacue PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_mediacue PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME mediacue COMMAND tst_mediacue)

qt_add_executable(tst_playbackmarkers
    tst_playbackmarkers.cpp
    ${PROJECT_SOURCE_DIR}/src/playbackmarkers.h
    ${PROJECT_SOURCE_DIR}/src/playbackmarkers.cpp
)
target_include_directories(tst_playbackmarkers PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_playbackmarkers PRIVATE Qt6::Core Qt6::Gui Qt6::Test proproto)
add_test(NAME playbackmarkers COMMAND tst_playbackmarkers)

qt_add_executable(tst_ccli
    tst_ccli.cpp
    ${PROJECT_SOURCE_DIR}/src/ccli.h
    ${PROJECT_SOURCE_DIR}/src/ccli.cpp
)
target_include_directories(tst_ccli PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_ccli PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME ccli COMMAND tst_ccli)

qt_add_executable(tst_audiolevel
    tst_audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
)
target_include_directories(tst_audiolevel PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_audiolevel PRIVATE Qt6::Core Qt6::Test)
add_test(NAME audiolevel COMMAND tst_audiolevel)

qt_add_executable(tst_clocktext
    tst_clocktext.cpp
    ${PROJECT_SOURCE_DIR}/src/clocktext.h
    ${PROJECT_SOURCE_DIR}/src/clocktext.cpp
)
target_include_directories(tst_clocktext PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_clocktext PRIVATE Qt6::Core Qt6::Test)
add_test(NAME clocktext COMMAND tst_clocktext)

qt_add_executable(tst_mediasettings
    tst_mediasettings.cpp
    ${PROJECT_SOURCE_DIR}/src/mediaeffects.h
    ${PROJECT_SOURCE_DIR}/src/mediaeffects.cpp
    ${PROJECT_SOURCE_DIR}/src/mediasettings.h
    ${PROJECT_SOURCE_DIR}/src/mediasettings.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
)
target_include_directories(tst_mediasettings PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_mediasettings PRIVATE Qt6::Core Qt6::Gui Qt6::Test proproto)
add_test(NAME mediasettings COMMAND tst_mediasettings)

qt_add_executable(tst_builds
    tst_builds.cpp
    ${PROJECT_SOURCE_DIR}/src/builds.h
    ${PROJECT_SOURCE_DIR}/src/builds.cpp
    ${PROJECT_SOURCE_DIR}/src/transitionkinds.h
    ${PROJECT_SOURCE_DIR}/src/transitionkinds.cpp
)
target_include_directories(tst_builds PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_builds PRIVATE Qt6::Core Qt6::Gui Qt6::Test proproto)
add_test(NAME builds COMMAND tst_builds)

qt_add_executable(tst_videoinputfile
    tst_videoinputfile.cpp
    ${PROJECT_SOURCE_DIR}/src/videoinputfile.h
    ${PROJECT_SOURCE_DIR}/src/videoinputfile.cpp
)
target_include_directories(tst_videoinputfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_videoinputfile PRIVATE Qt6::Core Qt6::Gui Qt6::Test proproto)
add_test(NAME videoinputfile COMMAND tst_videoinputfile)

qt_add_executable(tst_playlistactions
    tst_playlistactions.cpp
    ${PROJECT_SOURCE_DIR}/src/playlistactions.h
    ${PROJECT_SOURCE_DIR}/src/playlistactions.cpp
)
target_include_directories(tst_playlistactions PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_playlistactions PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME playlistactions COMMAND tst_playlistactions)

qt_add_executable(tst_communications
    tst_communications.cpp
    ${PROJECT_SOURCE_DIR}/src/communications.h
    ${PROJECT_SOURCE_DIR}/src/communications.cpp
)
target_include_directories(tst_communications PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_communications PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME communications COMMAND tst_communications)

qt_add_executable(tst_calendarfile
    tst_calendarfile.cpp
    ${PROJECT_SOURCE_DIR}/src/calendarfile.h
    ${PROJECT_SOURCE_DIR}/src/calendarfile.cpp
)
target_include_directories(tst_calendarfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_calendarfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME calendarfile COMMAND tst_calendarfile)

qt_add_executable(tst_textscroller
    tst_textscroller.cpp
    ${PROJECT_SOURCE_DIR}/src/textscroller.h
    ${PROJECT_SOURCE_DIR}/src/textscroller.cpp
)
target_include_directories(tst_textscroller PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_textscroller PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME textscroller COMMAND tst_textscroller)

qt_add_executable(tst_disabledatefile
    tst_disabledatefile.cpp
    ${PROJECT_SOURCE_DIR}/src/disabledatefile.h
    ${PROJECT_SOURCE_DIR}/src/disabledatefile.cpp
)
target_include_directories(tst_disabledatefile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_disabledatefile PRIVATE Qt6::Core Qt6::Test)
add_test(NAME disabledatefile COMMAND tst_disabledatefile)

qt_add_executable(tst_backgroundsoundfile
    tst_backgroundsoundfile.cpp
    ${PROJECT_SOURCE_DIR}/src/backgroundsoundfile.h
    ${PROJECT_SOURCE_DIR}/src/backgroundsoundfile.cpp
)
target_include_directories(tst_backgroundsoundfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_backgroundsoundfile PRIVATE Qt6::Core Qt6::Test)
add_test(NAME backgroundsoundfile COMMAND tst_backgroundsoundfile)

qt_add_executable(tst_framepacing
    tst_framepacing.cpp
    ${PROJECT_SOURCE_DIR}/src/framepacing.h
    ${PROJECT_SOURCE_DIR}/src/framepacing.cpp
)
target_include_directories(tst_framepacing PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_framepacing PRIVATE Qt6::Core Qt6::Test)
add_test(NAME framepacing COMMAND tst_framepacing)

qt_add_executable(tst_audiorouting
    tst_audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
)
target_include_directories(tst_audiorouting PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_audiorouting PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME audiorouting COMMAND tst_audiorouting)

qt_add_executable(tst_audiosetupfile
    tst_audiosetupfile.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/audiosetupfile.h
    ${PROJECT_SOURCE_DIR}/src/audiosetupfile.cpp
)
target_include_directories(tst_audiosetupfile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_audiosetupfile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME audiosetupfile COMMAND tst_audiosetupfile)

qt_add_executable(tst_audiomix
    tst_audiomix.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/audiomix.h
    ${PROJECT_SOURCE_DIR}/src/audiomix.cpp
)
target_include_directories(tst_audiomix PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_audiomix PRIVATE Qt6::Core Qt6::Test proproto PkgConfig::FFmpeg)
add_test(NAME audiomix COMMAND tst_audiomix)

qt_add_executable(tst_captureencoder
    tst_captureencoder.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/audiomix.h
    ${PROJECT_SOURCE_DIR}/src/audiomix.cpp
    ${PROJECT_SOURCE_DIR}/src/captureencoder.h
    ${PROJECT_SOURCE_DIR}/src/captureencoder.cpp
)
target_include_directories(tst_captureencoder PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_captureencoder PRIVATE Qt6::Core Qt6::Test proproto PkgConfig::FFmpeg)
add_test(NAME captureencoder COMMAND tst_captureencoder)

qt_add_executable(tst_captureaction
    tst_captureaction.cpp
    ${PROJECT_SOURCE_DIR}/src/captureaction.h
    ${PROJECT_SOURCE_DIR}/src/captureaction.cpp
)
target_include_directories(tst_captureaction PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_captureaction PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME captureaction COMMAND tst_captureaction)

qt_add_executable(tst_capturesettings
    tst_capturesettings.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/capturesettings.h
    ${PROJECT_SOURCE_DIR}/src/capturesettings.cpp
)
target_include_directories(tst_capturesettings PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_capturesettings PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME capturesettings COMMAND tst_capturesettings)

qt_add_executable(tst_capturefile
    tst_capturefile.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/capturesettings.h
    ${PROJECT_SOURCE_DIR}/src/capturesettings.cpp
    ${PROJECT_SOURCE_DIR}/src/capturefile.h
    ${PROJECT_SOURCE_DIR}/src/capturefile.cpp
)
target_include_directories(tst_capturefile PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_capturefile PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME capturefile COMMAND tst_capturefile)

qt_add_executable(tst_mediachannels
    tst_mediachannels.cpp
    ${PROJECT_SOURCE_DIR}/src/mediachannels.h
    ${PROJECT_SOURCE_DIR}/src/mediachannels.cpp
)
target_include_directories(tst_mediachannels PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_mediachannels PRIVATE Qt6::Core Qt6::Qml Qt6::Test PkgConfig::FFmpeg)
add_test(NAME mediachannels COMMAND tst_mediachannels)

qt_add_executable(tst_delayline
    tst_delayline.cpp
    ${PROJECT_SOURCE_DIR}/src/delayline.h
    ${PROJECT_SOURCE_DIR}/src/delayline.cpp
)
target_include_directories(tst_delayline PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_delayline PRIVATE Qt6::Core Qt6::Test)
add_test(NAME delayline COMMAND tst_delayline)

qt_add_executable(tst_slideselection
    tst_slideselection.cpp
    ${PROJECT_SOURCE_DIR}/src/slideselection.h
    ${PROJECT_SOURCE_DIR}/src/slideselection.cpp
)
target_include_directories(tst_slideselection PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_slideselection PRIVATE Qt6::Core Qt6::Test)
add_test(NAME slideselection COMMAND tst_slideselection)

qt_add_executable(tst_textformat
    tst_textformat.cpp
    ${PROJECT_SOURCE_DIR}/src/textformat.h
    ${PROJECT_SOURCE_DIR}/src/textformat.cpp
)
target_include_directories(tst_textformat PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_textformat PRIVATE Qt6::Core Qt6::Gui Qt6::Test)
add_test(NAME textformat COMMAND tst_textformat)

qt_add_executable(tst_fontnames
    tst_fontnames.cpp
    ${PROJECT_SOURCE_DIR}/src/fontnames.h
    ${PROJECT_SOURCE_DIR}/src/fontnames.cpp
)
target_include_directories(tst_fontnames PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_fontnames PRIVATE Qt6::Core Qt6::Test)
add_test(NAME fontnames COMMAND tst_fontnames)

qt_add_executable(tst_pptx
    tst_pptx.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxdeck.h
    ${PROJECT_SOURCE_DIR}/src/pptxdeck.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxzip.h
    ${PROJECT_SOURCE_DIR}/src/pptxzip.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxrtf.h
    ${PROJECT_SOURCE_DIR}/src/pptxrtf.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxfonts.h
    ${PROJECT_SOURCE_DIR}/src/pptxfonts.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxtext.h
    ${PROJECT_SOURCE_DIR}/src/pptxtext.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxwriter.h
    ${PROJECT_SOURCE_DIR}/src/pptxwriter.cpp
    ${PROJECT_SOURCE_DIR}/src/pptximport.h
    ${PROJECT_SOURCE_DIR}/src/pptximport.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxxml.h
    ${PROJECT_SOURCE_DIR}/src/pptxxml.cpp
    ${PROJECT_SOURCE_DIR}/src/pptxread.h
    ${PROJECT_SOURCE_DIR}/src/pptxread.cpp
    ${PROJECT_SOURCE_DIR}/src/zipreader.h
    ${PROJECT_SOURCE_DIR}/src/zipreader.cpp
    ${PROJECT_SOURCE_DIR}/src/textlayout.h
    ${PROJECT_SOURCE_DIR}/src/textlayout.cpp
    ${PROJECT_SOURCE_DIR}/src/richtext.h
    ${PROJECT_SOURCE_DIR}/src/richtext.cpp
    ${PROJECT_SOURCE_DIR}/src/fontnames.h
    ${PROJECT_SOURCE_DIR}/src/fontnames.cpp
    ${PROJECT_SOURCE_DIR}/src/fontresolver.h
    ${PROJECT_SOURCE_DIR}/src/fontresolver.cpp
    sessionlogstub.cpp
    pptxfixtures.h
    pptxfixtures.cpp
)
target_include_directories(tst_pptx PRIVATE ${PROJECT_SOURCE_DIR}/src)
# (Qt Quick for sessionlog.h, which the log's stand-in for the font lookup includes)
target_link_libraries(tst_pptx PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::Test proproto Fontconfig::Fontconfig ZLIB::ZLIB)
add_test(NAME pptx COMMAND tst_pptx)

qt_add_executable(tst_textfills
    tst_textfills.cpp
    ${PROJECT_SOURCE_DIR}/src/textfills.h
    ${PROJECT_SOURCE_DIR}/src/textfills.cpp
    ${PROJECT_SOURCE_DIR}/src/richtext.h
    ${PROJECT_SOURCE_DIR}/src/richtext.cpp
    ${PROJECT_SOURCE_DIR}/src/fontnames.h
    ${PROJECT_SOURCE_DIR}/src/fontnames.cpp
    ${PROJECT_SOURCE_DIR}/src/fontresolver.h
    ${PROJECT_SOURCE_DIR}/src/fontresolver.cpp
    ${PROJECT_SOURCE_DIR}/src/mediaeffects.h
    ${PROJECT_SOURCE_DIR}/src/mediaeffects.cpp
    ${PROJECT_SOURCE_DIR}/src/mediasettings.h
    ${PROJECT_SOURCE_DIR}/src/mediasettings.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    sessionlogstub.cpp
)
target_include_directories(tst_textfills PRIVATE ${PROJECT_SOURCE_DIR}/src)
# (Qt Quick for sessionlog.h, which the log's stand-in for the font lookup includes)
target_link_libraries(tst_textfills PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::Test proproto Fontconfig::Fontconfig)
add_test(NAME textfills COMMAND tst_textfills)

qt_add_executable(tst_textshadow
    tst_textshadow.cpp
    ${PROJECT_SOURCE_DIR}/src/textshadow.h
    ${PROJECT_SOURCE_DIR}/src/textshadow.cpp
)
target_include_directories(tst_textshadow PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_textshadow PRIVATE Qt6::Gui Qt6::Test)
add_test(NAME textshadow COMMAND tst_textshadow)

qt_add_executable(tst_zipreader
    tst_zipreader.cpp
    ${PROJECT_SOURCE_DIR}/src/zipreader.h
    ${PROJECT_SOURCE_DIR}/src/zipreader.cpp
)
target_include_directories(tst_zipreader PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_zipreader PRIVATE Qt6::Core Qt6::Test ZLIB::ZLIB)
add_test(NAME zipreader COMMAND tst_zipreader)

qt_add_executable(tst_songselect
    tst_songselect.cpp
    ${PROJECT_SOURCE_DIR}/src/songselect.h
    ${PROJECT_SOURCE_DIR}/src/songselect.cpp
    ${PROJECT_SOURCE_DIR}/src/chords.h
    ${PROJECT_SOURCE_DIR}/src/chords.cpp
)
target_include_directories(tst_songselect PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_songselect PRIVATE Qt6::Core Qt6::Test)
add_test(NAME songselect COMMAND tst_songselect)

qt_add_executable(tst_sourcesweep
    tst_sourcesweep.cpp
)
target_compile_definitions(tst_sourcesweep PRIVATE SIMPLEPRESENTER_QML_DIR="${PROJECT_SOURCE_DIR}/qml")
target_link_libraries(tst_sourcesweep PRIVATE Qt6::Core Qt6::Test)
add_test(NAME sourcesweep COMMAND tst_sourcesweep)

qt_add_executable(tst_timeline
    tst_timeline.cpp
    ${PROJECT_SOURCE_DIR}/src/timeline.h
    ${PROJECT_SOURCE_DIR}/src/timeline.cpp
)
target_include_directories(tst_timeline PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_timeline PRIVATE Qt6::Core Qt6::Test proproto)
add_test(NAME timeline COMMAND tst_timeline)

# (The player is one of the window's types, and its header names Qt's QML registration;
# it is built and tried here with no window.)
qt_add_executable(tst_timelineplayer
    tst_timelineplayer.cpp
    ${PROJECT_SOURCE_DIR}/src/timelineplayer.h
    ${PROJECT_SOURCE_DIR}/src/timelineplayer.cpp
    ${PROJECT_SOURCE_DIR}/src/timeline.h
    ${PROJECT_SOURCE_DIR}/src/timeline.cpp
)
target_include_directories(tst_timelineplayer PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_timelineplayer PRIVATE Qt6::Core Qt6::Qml Qt6::Test proproto)
add_test(NAME timelineplayer COMMAND tst_timelineplayer)

# (Its header names Qt's QML registration, for the one QML reaches it by.)
qt_add_executable(tst_dragstart
    tst_dragstart.cpp
    ${PROJECT_SOURCE_DIR}/src/dragstart.h
    ${PROJECT_SOURCE_DIR}/src/dragstart.cpp
)
target_include_directories(tst_dragstart PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_dragstart PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
add_test(NAME dragstart COMMAND tst_dragstart)

# The extended API (src/extendedapi.h): its table of operations and who may ask. Its
# page for people is held to the table by it.
qt_add_executable(tst_extendedapi
    tst_extendedapi.cpp
    ${PROJECT_SOURCE_DIR}/src/extendedapi.h
    ${PROJECT_SOURCE_DIR}/src/extendedapi.cpp
)
target_include_directories(tst_extendedapi PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_compile_definitions(tst_extendedapi PRIVATE REFERENCE_PAGE="${PROJECT_SOURCE_DIR}/docs/features/extended-api.md")
target_link_libraries(tst_extendedapi PRIVATE Qt6::Core Qt6::Network Qt6::Test)
add_test(NAME extendedapi COMMAND tst_extendedapi)

qt_add_executable(tst_mcp
    tst_mcp.cpp
    ${PROJECT_SOURCE_DIR}/src/mcp.h
    ${PROJECT_SOURCE_DIR}/src/mcp.cpp
    ${PROJECT_SOURCE_DIR}/src/mcpstdio.h
    ${PROJECT_SOURCE_DIR}/src/mcpstdio.cpp
    ${PROJECT_SOURCE_DIR}/src/extendedapi.h
    ${PROJECT_SOURCE_DIR}/src/extendedapi.cpp
)
target_include_directories(tst_mcp PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_mcp PRIVATE Qt6::Core Qt6::Network Qt6::Test)
add_test(NAME mcp COMMAND tst_mcp)

qt_add_executable(tst_playlistrows
    tst_playlistrows.cpp
    ${PROJECT_SOURCE_DIR}/src/playlistrows.h
    ${PROJECT_SOURCE_DIR}/src/playlistrows.cpp
)
target_include_directories(tst_playlistrows PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_playlistrows PRIVATE Qt6::Core Qt6::Gui Qt6::Test proproto)
add_test(NAME playlistrows COMMAND tst_playlistrows)

# (Its text is the app's own, which finds fonts: so the log's stand-in, as for the others.
# And it reads proconvert's source, to hold its list of properties to what the editor changes.)
qt_add_executable(tst_extendedapijson
    tst_extendedapijson.cpp
    ${PROJECT_SOURCE_DIR}/src/extendedapijson.h
    ${PROJECT_SOURCE_DIR}/src/extendedapijson.cpp
    ${PROJECT_SOURCE_DIR}/src/richtext.h
    ${PROJECT_SOURCE_DIR}/src/richtext.cpp
    ${PROJECT_SOURCE_DIR}/src/fontnames.h
    ${PROJECT_SOURCE_DIR}/src/fontnames.cpp
    ${PROJECT_SOURCE_DIR}/src/fontresolver.h
    ${PROJECT_SOURCE_DIR}/src/fontresolver.cpp
    sessionlogstub.cpp
)
target_include_directories(tst_extendedapijson PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_compile_definitions(tst_extendedapijson PRIVATE PROCONVERT_SOURCE="${PROJECT_SOURCE_DIR}/src/proconvert.cpp")
target_link_libraries(tst_extendedapijson PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::Test Fontconfig::Fontconfig)
add_test(NAME extendedapijson COMMAND tst_extendedapijson)

# A presentation's slides and what is on them changed (src/presentationedit.h,
# src/slideedit.h, and the slides made another size, src/slidesize.h): on presentations
# as the files have them, so with what reads and writes a slide (proconvert and what it
# draws on), which the app's own tests otherwise reach only through the app.
qt_add_executable(tst_presentationedit
    tst_presentationedit.cpp
    ${PROJECT_SOURCE_DIR}/src/presentationedit.h
    ${PROJECT_SOURCE_DIR}/src/presentationedit.cpp
    ${PROJECT_SOURCE_DIR}/src/slideedit.h
    ${PROJECT_SOURCE_DIR}/src/slideedit.cpp
    ${PROJECT_SOURCE_DIR}/src/slidesize.h
    ${PROJECT_SOURCE_DIR}/src/slidesize.cpp
    ${PROJECT_SOURCE_DIR}/src/extendedapijson.h
    ${PROJECT_SOURCE_DIR}/src/extendedapijson.cpp
    ${PROJECT_SOURCE_DIR}/src/arrangementedit.h
    ${PROJECT_SOURCE_DIR}/src/arrangementedit.cpp
    ${PROJECT_SOURCE_DIR}/src/ccli.h
    ${PROJECT_SOURCE_DIR}/src/ccli.cpp
    ${PROJECT_SOURCE_DIR}/src/chords.h
    ${PROJECT_SOURCE_DIR}/src/chords.cpp
    ${PROJECT_SOURCE_DIR}/src/groupedit.h
    ${PROJECT_SOURCE_DIR}/src/groupedit.cpp
    ${PROJECT_SOURCE_DIR}/src/labelfile.h
    ${PROJECT_SOURCE_DIR}/src/labelfile.cpp
    ${PROJECT_SOURCE_DIR}/src/proconvert.h
    ${PROJECT_SOURCE_DIR}/src/proconvert.cpp
    ${PROJECT_SOURCE_DIR}/src/workspacefiles.h
    ${PROJECT_SOURCE_DIR}/src/workspacefiles.cpp
    ${PROJECT_SOURCE_DIR}/src/reflow.h
    ${PROJECT_SOURCE_DIR}/src/reflow.cpp
    ${PROJECT_SOURCE_DIR}/src/richtext.h
    ${PROJECT_SOURCE_DIR}/src/richtext.cpp
    ${PROJECT_SOURCE_DIR}/src/builds.h
    ${PROJECT_SOURCE_DIR}/src/builds.cpp
    ${PROJECT_SOURCE_DIR}/src/textscroller.h
    ${PROJECT_SOURCE_DIR}/src/textscroller.cpp
    ${PROJECT_SOURCE_DIR}/src/clocktext.h
    ${PROJECT_SOURCE_DIR}/src/clocktext.cpp
    ${PROJECT_SOURCE_DIR}/src/fontresolver.h
    ${PROJECT_SOURCE_DIR}/src/fontresolver.cpp
    ${PROJECT_SOURCE_DIR}/src/linejoin.h
    ${PROJECT_SOURCE_DIR}/src/linejoin.cpp
    ${PROJECT_SOURCE_DIR}/src/mediasettings.h
    ${PROJECT_SOURCE_DIR}/src/mediasettings.cpp
    ${PROJECT_SOURCE_DIR}/src/rtf.h
    ${PROJECT_SOURCE_DIR}/src/rtf.cpp
    ${PROJECT_SOURCE_DIR}/src/rtfwriter.h
    ${PROJECT_SOURCE_DIR}/src/rtfwriter.cpp
    ${PROJECT_SOURCE_DIR}/src/textfills.h
    ${PROJECT_SOURCE_DIR}/src/textfills.cpp
    ${PROJECT_SOURCE_DIR}/src/timers.h
    ${PROJECT_SOURCE_DIR}/src/timers.cpp
    ${PROJECT_SOURCE_DIR}/src/videoinputfile.h
    ${PROJECT_SOURCE_DIR}/src/videoinputfile.cpp
    ${PROJECT_SOURCE_DIR}/src/audiorouting.h
    ${PROJECT_SOURCE_DIR}/src/audiorouting.cpp
    ${PROJECT_SOURCE_DIR}/src/fontnames.h
    ${PROJECT_SOURCE_DIR}/src/fontnames.cpp
    ${PROJECT_SOURCE_DIR}/src/transitionkinds.h
    ${PROJECT_SOURCE_DIR}/src/transitionkinds.cpp
    ${PROJECT_SOURCE_DIR}/src/mediaeffects.h
    ${PROJECT_SOURCE_DIR}/src/mediaeffects.cpp
    ${PROJECT_SOURCE_DIR}/src/colortriggers.h
    ${PROJECT_SOURCE_DIR}/src/colortriggers.cpp
    ${PROJECT_SOURCE_DIR}/src/audiolevel.h
    ${PROJECT_SOURCE_DIR}/src/audiolevel.cpp
    sessionlogstub.cpp
)
target_include_directories(tst_presentationedit PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_presentationedit PRIVATE Qt6::Core Qt6::Gui Qt6::Quick Qt6::Test proproto Fontconfig::Fontconfig)
add_test(NAME presentationedit COMMAND tst_presentationedit)

# Timecode read out of sound (src/ltc.h), on sound made for it (ltcmaker.h)
qt_add_executable(tst_ltc
    tst_ltc.cpp
    ltcmaker.h
    ${PROJECT_SOURCE_DIR}/src/ltc.h
    ${PROJECT_SOURCE_DIR}/src/ltc.cpp
)
target_include_directories(tst_ltc PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_ltc PRIVATE Qt6::Core Qt6::Test)
add_test(NAME ltc COMMAND tst_ltc)

# The rules of timecode (src/timecode.h): its formats, when it starts, jumps and stops,
# and which presentation it is in
qt_add_executable(tst_timecode
    tst_timecode.cpp
    ltcmaker.h
    ${PROJECT_SOURCE_DIR}/src/timecode.h
    ${PROJECT_SOURCE_DIR}/src/timecode.cpp
    ${PROJECT_SOURCE_DIR}/src/ltc.h
    ${PROJECT_SOURCE_DIR}/src/ltc.cpp
)
target_include_directories(tst_timecode PRIVATE ${PROJECT_SOURCE_DIR}/src)
target_link_libraries(tst_timecode PRIVATE Qt6::Core Qt6::Test)
add_test(NAME timecode COMMAND tst_timecode)
