import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Stand-in for the shell's app library, which a cloned (third-party) dock
// is not given: lists, names, icons and launches desktop entries itself.
QtObject {
  id: lib
  signal appsChanged()
  signal removalNeedsTerminal()

  property int _count: DesktopEntries.applications.values.length
  on_CountChanged: appsChanged()

  function entryName(entry) { return entry ? String(entry.name || entry.id || "") : "" }
  function entrySubtext(entry) { return entry ? String(entry.genericName || entry.comment || "") : "" }
  function version(entry) { return "" }
  function refreshIcons() { if (!iconIndexScan.running) iconIndexScan.running = true }
  function refreshVersions() {}
  function dockClickMode(desktopId) { return "" }

  function sortedEntries(query) {
    var q = String(query || "").toLowerCase().trim()
    var values = (DesktopEntries.applications.values || []).filter(function(e) {
      if (!e || e.noDisplay) return false
      if (!q) return true
      return (String(e.name || "") + " " + String(e.genericName || "") + " " + String(e.id || "")).toLowerCase().indexOf(q) !== -1
    })
    values.sort(function(a, b) { return lib.entryName(a).localeCompare(lib.entryName(b)) })
    return values.map(function(e) { return { entry: e } })
  }

  // Icons resolved the way the shell does: from an index of app icons that
  // puts the user's icon dir first, where Omarchy keeps its themed icons.
  readonly property string userIconsPath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/icons/"
  property var iconIndex: ({})
  property var pendingIconIndex: ({})
  property int themeRevision: 0

  function iconSource(icon) {
    var revision = lib.themeRevision
    function indexedUrl(name) {
      var path = Object.prototype.hasOwnProperty.call(lib.iconIndex, name) ? lib.iconIndex[name] : ""
      return path ? Util.fileUrl(path) + (path.indexOf(lib.userIconsPath) === 0 ? "?theme=" + revision : "") : ""
    }
    var list = Array.isArray(icon) ? icon : [icon]
    for (var i = 0; i < list.length; i++) {
      var name = String(list[i] || "")
      if (!name) continue
      if (name.indexOf("file://") === 0 || name.indexOf("image://") === 0) return name
      if (name.charAt(0) === "/") return Util.fileUrl(name)
      var found = indexedUrl(name)
      if (found) return found
      var themed = Quickshell.iconPath(name, true)
      if (themed.length > 0) return themed
    }
    return indexedUrl("application-x-executable") || Quickshell.iconPath("application-x-executable", true)
  }

  function indexIconLine(path) {
    var value = String(path || "").trim()
    if (!value) return
    var file = value.slice(value.lastIndexOf("/") + 1)
    var dot = file.lastIndexOf(".")
    var name = dot > 0 ? file.slice(0, dot) : file
    if (name && lib.pendingIconIndex[name] === undefined) lib.pendingIconIndex[name] = value
  }

  function iconIndexScanCommand() {
    // List one winning app/device icon per basename across the XDG icon dirs
    // and /usr/share/pixmaps as "<path>" lines. Some desktop entries, such as
    // Print Settings, use device icons like "printer" instead of app icons,
    // and the generic application-x-executable fallback PNG lives under
    // mimetypes (where Qt's Adwaita lookup otherwise picks the 16x16 PNG, and
    // Adwaita's scalable SVG uses nested clipPaths that QtSvg misrenders).
    // Deduplicating in awk keeps SVG ahead of PNG, preserves XDG directory
    // precedence, prefers Adwaita/AdwaitaLegacy/hicolor over unrelated themes
    // within a directory, picks the largest PNG size, and avoids streaming
    // thousands of shadowed duplicates into QML.
    return [
      'dirs=("$HOME/.icons" "${XDG_DATA_HOME:-$HOME/.local/share}/icons");',
      'IFS=":" read -ra xdg_dirs <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}";',
      'for d in "${xdg_dirs[@]}"; do [[ -n $d ]] && dirs+=("$d/icons"); done;',
      '{',
      '  for base in "${dirs[@]}"; do',
      '    [[ -d $base ]] && find "$base" \\( \\( -path "*/apps/*" -o -path "*/devices/*" \\) \\( -name "*.svg" -o -name "*.png" \\) -o \\( -path "*/mimetypes/*" -name "application-x-executable.png" \\) \\) 2>/dev/null;',
      '    echo;',
      '  done;',
      '  find /usr/share/pixmaps -maxdepth 1 \\( -name "*.svg" -o -name "*.png" \\) 2>/dev/null;',
      '} | awk \'',
      '!length { dir++; next }',
      '{',
      '  name = $0; sub(/^.*\\//, "", name); sub(/\\.[^.]+$/, "", name);',
      '  if (!length(name)) next;',
      '  is_png = !/\\.svg$/;',
      '  tier = ($0 ~ /\\/(Adwaita|AdwaitaLegacy|hicolor)\\//) ? 0 : ($0 ~ /\\/HighContrast\\//) ? 2 : 1;',
      '  sz = is_png && match($0, /\\/[0-9]+x[0-9]+[@\\/]/) ? substr($0, RSTART + 1) + 0 : 0;',
      '  if (!(name in best)) {',
      '    order[++count] = name;',
      '    best[name] = $0; best_png[name] = is_png; best_dir[name] = dir; best_tier[name] = tier; best_sz[name] = sz;',
      '  } else if (!is_png) {',
      '    if (best_png[name] || (dir == best_dir[name] && tier < best_tier[name])) { best[name] = $0; best_png[name] = 0; best_dir[name] = dir; best_tier[name] = tier; best_sz[name] = 0 }',
      '  } else if (best_png[name] && (dir < best_dir[name] || (dir == best_dir[name] && (tier < best_tier[name] || (tier == best_tier[name] && sz > best_sz[name]))))) {',
      '    best[name] = $0; best_dir[name] = dir; best_tier[name] = tier; best_sz[name] = sz;',
      '  }',
      '}',
      'END {',
      '  for (i = 1; i <= count; i++) if (!best_png[order[i]]) print best[order[i]];',
      '  for (i = 1; i <= count; i++) if (best_png[order[i]]) print best[order[i]];',
      '}\''
    ].join(' ')
  }

  property Process iconIndexScan: Process {
    command: ["bash", "-c", lib.iconIndexScanCommand()]
    running: true
    stdout: SplitParser { onRead: function(line) { lib.indexIconLine(line) } }
    onStarted: lib.pendingIconIndex = ({})
    onExited: lib.iconIndex = lib.pendingIconIndex
  }

  // A theme switch redraws Omarchy's icons in place and bumps this file.
  property FileView iconsRevision: FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/icons.revision"
    watchChanges: true
    printErrors: false
    onFileChanged: {
      lib.themeRevision++
      if (!lib.iconIndexScan.running) lib.iconIndexScan.running = true
    }
  }

  function launch(desktopId, name) {
    var id = String(desktopId || "")
    if (!id) return
    var entry = DesktopEntries.byId(id)
    if (entry && entry.runInTerminal) {
      var cmd = (entry.command || []).filter(function(w) { return !/^%[a-zA-Z]$/.test(String(w)) })
      if (cmd.length > 0) { Util.execArgv(["omarchy-launch-tui"].concat(cmd)); return }
    }
    Util.execArgv(["uwsm-app", "--", "gtk-launch", "--", id + ".desktop"])
  }

  function remove(desktopId, name) {}
}
