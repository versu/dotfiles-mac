hs.autoLaunch(true)

-- Finder の操作を Windows のエクスプローラーに寄せる
-- Finder で フォルダ選択中にEnter を押すと名前の変更になるが、これをWindowsと同様に開く動作に変更する。

local FINDER_BUNDLE_ID = "com.apple.finder"

-- 文字入力中の Enter（名前の変更・検索欄など）は横取りしない
local TEXT_INPUT_ROLES = {
  AXTextField = true,
  AXTextArea = true,
  AXSearchField = true,
  AXComboBox = true,
}

-- フォーカスが Finder のファイル一覧（またはデスクトップ）にあるかを判定する。
-- Raycast などのパネルは前面アプリを Finder のままにして開くため、
-- 前面アプリだけでなくフォーカス中の要素の持ち主まで確認する。
local function isFinderFileListFocused()
  local app = hs.application.frontmostApplication()
  if not app or app:bundleID() ~= FINDER_BUNDLE_ID then
    return false
  end

  local focused = hs.axuielement.systemWideElement():attributeValue("AXFocusedUIElement")
  if not focused or focused:pid() ~= app:pid() then
    return false
  end
  if TEXT_INPUT_ROLES[focused:attributeValue("AXRole")] then
    return false
  end

  -- 確認ダイアログやシートでは Enter を既定ボタンの決定に使うため対象外にする。
  -- デスクトップはウィンドウを持たないので、ウィンドウなしは対象に含める。
  local window = focused:attributeValue("AXWindow")
  return window == nil or window:attributeValue("AXSubrole") == "AXStandardWindow"
end

-- Enter で選択中のファイル・フォルダを開く（Finder 標準では名前の変更になる）。
-- テンキー側の Enter は対象外。Karabiner が F2 をテンキー Enter に変換して
-- 名前の変更に使っているため。
-- ガベージコレクションで監視が止まらないよう、グローバルに保持する。
finderEnterToOpen = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(event)
  if event:getKeyCode() ~= hs.keycodes.map["return"] or next(event:getFlags()) ~= nil then
    return false
  end
  if not isFinderFileListFocused() then
    return false
  end

  return true, {
    hs.eventtap.event.newKeyEvent({ "cmd" }, "down", true),
    hs.eventtap.event.newKeyEvent({ "cmd" }, "down", false),
  }
end)
finderEnterToOpen:start()

-- Windows App 操作中は画面下端で Mac の Dock を出さず、Windows のタスクバーを出せるようにする。
-- Dock は全画面表示中でも下端にカーソルを押し当てると表示され、表示待ち時間の設定
-- （autohide-delay）も効かないため、Windows App が前面にある間だけ Dock を左端へ移す。
-- 位置の変更は Dock の再起動なしで即座に反映される。

local WINDOWS_APP_BUNDLE_ID = "com.microsoft.rdc.macos"
local DOCK_EDGE_NORMAL = "bottom"
local DOCK_EDGE_WHILE_REMOTE = "left"

local function currentDockEdge()
  local ok, edge = hs.osascript.applescript(
    'tell application "System Events" to get screen edge of dock preferences as text')
  if not ok then
    return nil
  end
  return edge
end

-- Dock の表示位置を切り替える。同じ位置のときは何もしない。
local function setDockEdge(edge)
  if currentDockEdge() == edge then
    return
  end
  local ok, _, detail = hs.osascript.applescript(
    'tell application "System Events" to set screen edge of dock preferences to ' .. edge)
  if not ok then
    hs.printf("Dock の位置を %s に変更できなかった: %s", edge, hs.inspect(detail))
  end
end

local function isWindowsAppFrontmost()
  local app = hs.application.frontmostApplication()
  return app ~= nil and app:bundleID() == WINDOWS_APP_BUNDLE_ID
end

local function syncDockWithFrontmostApp()
  setDockEdge(isWindowsAppFrontmost() and DOCK_EDGE_WHILE_REMOTE or DOCK_EDGE_NORMAL)
end

-- ガベージコレクションで監視が止まらないよう、グローバルに保持する。
dockMoverForWindowsApp = hs.application.watcher.new(function(_, eventType, _)
  if eventType == hs.application.watcher.activated
    or eventType == hs.application.watcher.terminated then
    syncDockWithFrontmostApp()
  end
end)
dockMoverForWindowsApp:start()

-- 前回の Hammerspoon 終了時に位置を戻し損ねていても、起動時の状態に合わせ直す。
syncDockWithFrontmostApp()
