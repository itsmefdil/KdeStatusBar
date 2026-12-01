#!/usr/bin/env python3
# Dev only: inject a hook into the *installed* StatusBar.qml that renders the bar in the
# three monochrome modes to PNG files (grabToImage, no screen capture). Usage:
#   scripts/install.sh && scripts/dev-hook-bar.py OUTDIR && plasmawindowed <id>; scripts/install.sh
import os, sys
out = sys.argv[1]
p = os.path.expanduser("~/.local/share/plasma/plasmoids/io.github.itsmefdil.kdestatusbar/contents/ui/StatusBar.qml")
s = open(p).read()
s = s.rstrip()[:-1] + '''
    function shot(name) { bar.grabToImage(r => r.saveToFile("%(out)s/bar-" + name + ".png"), Qt.size(bar.width * 3, bar.height * 3)); }
    Timer { interval: 1500; running: true; onTriggered: { for (let i = 0; i < list.count; ++i) { const b = list.itemAtIndex(i); console.log("HOOK", b.itemId, "mono", b.iconIsMonochrome, "split", b.split, "sym", b.iconIsSymbolic); } Plasmoid.configuration.monochromeMode = "auto"; } }
    Timer { interval: 2000; running: true; onTriggered: bar.shot("auto") }
    Timer { interval: 2300; running: true; onTriggered: Plasmoid.configuration.monochromeMode = "all" }
    Timer { interval: 2800; running: true; onTriggered: bar.shot("all") }
    Timer { interval: 3100; running: true; onTriggered: Plasmoid.configuration.monochromeMode = "none" }
    Timer { interval: 3600; running: true; onTriggered: bar.shot("none") }
    Timer { interval: 4200; running: true; onTriggered: { Plasmoid.configuration.monochromeMode = "auto"; Qt.quit(); } }
}
''' % {"out": out}
s = s.replace('    implicitHeight: Tokens.iconSize', '    implicitHeight: 28')
open(p, 'w').write(s)
