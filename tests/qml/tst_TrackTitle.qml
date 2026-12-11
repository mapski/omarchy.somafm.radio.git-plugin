import QtQuick
import QtTest

TestCase {
    id: testCase
    name: "TrackTitle"
    when: windowShown
    width: 360
    height: 120
    visible: true
    readonly property var component: Qt.createComponent(Qt.resolvedUrl("../../TrackTitle.qml"))
    property var view
    property var label
    function init() {
        compare(component.status, Component.Ready, component.errorString())
        view = createTemporaryObject(component, testCase, {width: 100, active: true, reduceMotion: false, text: "Long enough to scroll"})
        verify(view !== null)
        view.font.pixelSize = 16
        label = findChild(view, "songText")
        verify(label !== null)
    }
    function test_long_title_reaches_last_character_and_repeats() {
        // Leave a short, measured overflow so this exercises the real animation promptly.
        view.width = Math.floor(label.implicitWidth) - 15
        compare(label.x, 0)
        tryVerify(() => Math.abs((label.x + label.width) - view.width) < 1, 4500)
        tryCompare(label, "x", 0, 3500)
    }
    function test_short_title_stays_still() {
        view.text = "Echo"
        wait(1600)
        compare(label.x, 0)
        verify(label.width <= view.width)
    }
    function test_restarts_for_equal_width_track_and_stops_when_closed() {
        view.font.family = "monospace"
        view.text = "First recording"
        view.width = Math.floor(label.implicitWidth) - 24
        tryVerify(() => label.x < -3, 4000)
        view.text = "Other recording"
        tryCompare(label, "x", 0, 250)
        tryVerify(() => label.x < -3, 4000)
        view.active = false
        tryCompare(label, "x", 0, 250)
        wait(1600)
        compare(label.x, 0)
    }
    function test_direction_follows_a_right_to_left_title() {
        view.text = "מוזיקה ארוכה לערב"
        view.width = Math.floor(label.implicitWidth) - 18
        tryVerify(() => label.x < -17, 300)
        tryCompare(label, "x", 0, 4000)
    }
    function test_switch_to_wider_layout_resets_when_title_fits() {
        tryVerify(() => label.x < -3, 4000)
        view.width = Math.ceil(label.implicitWidth) + 1
        tryCompare(label, "x", 0, 250)
        wait(1400)
        compare(label.x, 0)
    }
    function test_reduced_motion_shows_full_title_on_multiple_lines() {
        view.reduceMotion = true
        view.text = "First movement, second movement, and finale"
        tryVerify(() => label.lineCount > 1)
        compare(label.truncated, false)
        compare(view.height, label.implicitHeight)
        compare(label.x, 0)
    }
}
