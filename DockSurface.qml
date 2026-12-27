import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

// The card under the toolbar, its popovers, the quick bar and the HUD: the
// shell's popup colours, border and corner radius. `quiet` is for the surfaces
// that stay on screen while drawing, which get a thinner, fainter edge.
Ui.BorderSurface {
  property bool quiet: false

  color: Commons.Color.popups.background
  radius: Style.cornerRadius
  borderSpec: quiet
    ? Commons.Border.flat(Commons.Util.alpha(Commons.Color.popups.border, 0.5), 1)
    : Commons.Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
}
