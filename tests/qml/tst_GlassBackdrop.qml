import QtQuick
import QtTest
import "../.." as Radio

TestCase {
    id: testCase
    name: "GlassBackdrop"
    property color theme: "#101717"
    Rectangle {
        id: card
        color: testCase.theme
        opacity: 1
        Radio.GlassBackdrop {
            id: backdrop
            surface: card
            base: testCase.theme
            accent: "#9bcc9c"
            foreground: "#e5e3d5"
            finish: "theme"
            intensity: .14
        }
    }
    Rectangle { id: otherPanel; color: testCase.theme }

    function init() {
        backdrop.surface = card
        backdrop.finish = "theme"
        backdrop.intensity = .14
        testCase.theme = "#101717"
    }
    function test_opaque_theme_only_changes_own_fill() {
        compare(card.color.a, 1)
        backdrop.finish = "glass"
        verify(backdrop.blurEnabled)
        verify(card.color.a > .5 && card.color.a < .85)
        compare(card.opacity, 1)
        compare(otherPanel.color, testCase.theme)
        const initial = card.color.a
        backdrop.intensity = 1
        verify(card.color.a < initial)
        verify(card.color.a >= .49)
        backdrop.finish = "theme"
        compare(card.color, testCase.theme)
        verify(!backdrop.blurEnabled)
    }
    function test_theme_binding_survives_glass_and_solid() {
        backdrop.finish = "glass"
        testCase.theme = "#99eff1f5"
        compare(card.color.r, testCase.theme.r)
        backdrop.finish = "solid"
        verify(!backdrop.blurEnabled)
        compare(backdrop.color.a, 1)
        backdrop.finish = "theme"
        compare(card.color, testCase.theme)
        testCase.theme = "#44211234"
        compare(card.color, testCase.theme)
        compare(backdrop.color.a, 0)
    }
    function test_unknown_surface_falls_back_safely() {
        backdrop.finish = "glass"
        backdrop.surface = null
        verify(!backdrop.blurEnabled)
        compare(card.color, testCase.theme)
        verify(backdrop.color.a > 0)
    }
}
