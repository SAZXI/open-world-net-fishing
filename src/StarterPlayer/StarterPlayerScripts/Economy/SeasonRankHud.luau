--!strict
-- Live seasonal rank tracker. Server snapshots own all rank and RP values.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local root = script.Parent.Parent
local Ui = require(root:WaitForChild("NauticalUi"))
local Motion = require(root:WaitForChild("HudMotion"))
local Glyphs = require(root:WaitForChild("HudGlyphs"))
local C = Ui.Colors
local Hud = {}
local gui: ScreenGui? = nil
local button: TextButton? = nil
local rankLabel: TextLabel? = nil
local header: TextLabel? = nil
local caption: TextLabel? = nil
local fill: Frame? = nil
local badge: Frame? = nil
local edge: UIStroke? = nil
local tip: TextLabel? = nil
local tween: Tween? = nil
local ratio = -1

local function round(parent: GuiObject, radius: number)
 local corner = Instance.new("UICorner")
 corner.CornerRadius = UDim.new(0, radius)
 corner.Parent = parent
end
local function label(parent: GuiObject, pos: UDim2, size: UDim2, font: Font, px: number): TextLabel
 local l = Instance.new("TextLabel")
 l.BackgroundTransparency = 1
 l.Position = pos
 l.Size = size
 l.FontFace = font
 l.TextSize = px
 l.TextColor3 = C.Cream
 l.TextXAlignment = Enum.TextXAlignment.Left
 l.TextTruncate = Enum.TextTruncate.AtEnd
 l.Parent = parent
 return l
end
local function number(value: any): number?
 if typeof(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return nil end
 return math.max(0, math.floor(value + 0.5))
end
local function commas(n: number): string
 local s = tostring(n)
 while true do
  local nextS, count = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
  s = nextS
  if count == 0 then return s end
 end
end
function Hud.Update(state: { [string]: any })
 local b, r, h, c, f, crest, stroke = button, rankLabel, header, caption, fill, badge, edge
 if not b or not r or not h or not c or not f or not crest or not stroke then return end
 local rp, minimum, nextRp = number(state.rp), number(state.minRankRp), number(state.nextRankRp)
 local color = C.Brass
 if typeof(state.colorRGB) == "table" then
  local rgb = state.colorRGB
  if number(rgb[1]) and number(rgb[2]) and number(rgb[3]) then
   color = Color3.fromRGB(math.clamp(rgb[1],0,255), math.clamp(rgb[2],0,255), math.clamp(rgb[3],0,255))
  end
 end
 r.Text = if typeof(state.displayName) == "string" then state.displayName else "Season Rank"
 r.TextColor3 = color:Lerp(C.Cream, 0.35)
 stroke.Color = color
 crest.BackgroundColor3 = color
 f.BackgroundColor3 = color
 local global = number(state.globalRank)
 local status = if state.isAutoFrozen == true then "Auto RP frozen"
  elseif state.isGoldClamped == true then "Challenge to advance"
  elseif (number(state.maxShieldCharges) or 0) > 0 then string.format("Shield %d/%d", number(state.shieldCharges) or 0, number(state.maxShieldCharges) or 0)
  else "Ranked fishing"
 h.Text = if state.isAutoFrozen == true then "RANK · AUTO FROZEN"
  elseif state.isGoldClamped == true then "RANK · CHALLENGE REQUIRED"
  elseif (number(state.maxShieldCharges) or 0) > 0 then string.upper(status)
  elseif global then "SEASON RANK · #" .. tostring(global) else "SEASON RANK"
 local value = 0
 if rp and minimum then
  if nextRp and nextRp > minimum then
   value = math.clamp((rp - minimum) / (nextRp - minimum), 0, 1)
   c.Text = commas(rp) .. " / " .. commas(nextRp) .. " RP"
  else
   value = 1
   c.Text = commas(rp) .. " RP"
  end
 else
  c.Text = "Waiting for rank data"
 end
 if tip then tip.Text = (if typeof(state.seasonName) == "string" then state.seasonName else "Season Rank") .. "\n" .. status .. (if global then " · #" .. tostring(global) .. " global" else "") end
 if value ~= ratio then
  ratio = value
  if tween then tween:Cancel() end
  if Motion.IsReduced() then
   f.Size = UDim2.fromScale(value, 1)
  else
   tween = TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.fromScale(value, 1)})
   if tween then tween:Play() end
  end
 end
 b.Visible = true
end
function Hud.Init(open: () -> ())
 if gui then return end
 local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
 local g = Instance.new("ScreenGui")
 g.Name = "SeasonRankHUD"
 g.ResetOnSpawn = false
 g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
 g.DisplayOrder = 16
 g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
 g.Parent = playerGui
 gui = g
 local b = Instance.new("TextButton")
 b.Name = "SeasonRankTracker"
 b.AnchorPoint = Vector2.new(1, 0)
 b.Text = ""
 b.Visible = false
 b.Parent = g
 button = b
 round(b, 13)
 Ui.Surface(b, false)
 edge = b:FindFirstChildOfClass("UIStroke")
 local emblem = Instance.new("Frame")
 emblem.AnchorPoint = Vector2.new(0, 0.5)
 emblem.Position = UDim2.new(0, 12, 0.5, 0)
 emblem.Size = UDim2.fromOffset(34, 34)
 emblem.Rotation = 45
 emblem.BackgroundColor3 = C.Brass
 emblem.BorderSizePixel = 0
 emblem.Parent = b
 round(emblem, 7)
 badge = emblem
 local center = Instance.new("Frame")
 center.AnchorPoint = Vector2.new(0.5, 0.5)
 center.Position = UDim2.fromScale(0.5, 0.5)
 center.Size = UDim2.fromOffset(26, 26)
 center.Rotation = -45
 center.BackgroundColor3 = C.Deep
 center.BorderSizePixel = 0
 center.Parent = emblem
 round(center, 5)
 Glyphs.Draw(center, "Compass", UDim2.fromOffset(2, 2), 22)
 header = label(b, UDim2.fromOffset(58, 5), UDim2.new(1, -76, 0, 16), Ui.Fonts.Strong, 11)
 header.Text = "SEASON RANK"
 header.TextColor3 = C.Muted
 rankLabel = label(b, UDim2.fromOffset(58, 20), UDim2.new(1, -78, 0, 23), Ui.Fonts.Display, 17)
 rankLabel.Text = "Loading…"
 caption = label(b, UDim2.fromOffset(58, 43), UDim2.new(1, -72, 0, 17), Ui.Fonts.Text, 12)
 caption.Text = ""
 local track = Instance.new("Frame")
 track.Position = UDim2.new(0, 58, 1, -10)
 track.Size = UDim2.new(1, -72, 0, 5)
 track.BackgroundColor3 = C.Deep
 track.BorderSizePixel = 0
 track.ClipsDescendants = true
 track.Parent = b
 round(track, 3)
 local bar = Instance.new("Frame")
 bar.Size = UDim2.fromScale(0, 1)
 bar.BorderSizePixel = 0
 bar.Parent = track
 round(bar, 3)
 fill = bar
 local tooltip = Instance.new("TextLabel")
 tooltip.Name = "SeasonDetails"
 tooltip.AnchorPoint = Vector2.new(1, 0)
 tooltip.Size = UDim2.fromOffset(250, 52)
 tooltip.FontFace = Ui.Fonts.Text
 tooltip.TextColor3 = C.Cream
 tooltip.TextSize = 13
 tooltip.TextWrapped = true
 tooltip.Visible = false
 tooltip.ZIndex = 5
 tooltip.Parent = g
 round(tooltip, 10)
 Ui.Surface(tooltip, false)
 tip = tooltip
 local function showTip(show: boolean)
  tooltip.Position = UDim2.new(1, -14, 0, b.Position.Y.Offset + b.AbsoluteSize.Y + 6)
  tooltip.Visible = show and b.Visible
  if show and caption and not string.find(tooltip.Text, caption.Text, 1, true) then
   tooltip.Text ..= "\n" .. caption.Text
  end
 end
 b.MouseEnter:Connect(function() showTip(true) end)
 b.MouseLeave:Connect(function() showTip(false) end)
 b.SelectionGained:Connect(function() showTip(true) end)
 b.SelectionLost:Connect(function() showTip(false) end)
 Motion.Button(b)
 b.Activated:Connect(function() showTip(false); open() end)
 local function layout()
  local camera = workspace.CurrentCamera
  local v = if camera then camera.ViewportSize else Vector2.new(1024, 768)
  local safeSize = if g.AbsoluteSize.X > 0 and g.AbsoluteSize.Y > 0 then g.AbsoluteSize else v
  local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
   or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
  local isPhone = isTouch and math.min(safeSize.X, safeSize.Y) < 500
  local compact = isTouch or v.X < 800 or v.Y < 500
  local width = if isPhone then 106 elseif compact then 136 else 143
  local edgeMargin = if isPhone then 10 else 14
  local height = if isPhone then 34 elseif isTouch then 44 else 35
  local topY = if isPhone then 48 else 58
  b.Size = UDim2.fromOffset(width, height)
  b.Position = UDim2.new(1, -edgeMargin, 0, topY)
  local embPx = if isPhone then 16 else 20
  emblem.Size = UDim2.fromOffset(embPx, embPx)
  emblem.Position = UDim2.new(0, if isPhone then 8 else 9, 0.5, -1)
  center.Size = UDim2.fromOffset(if isPhone then 13 else 17, if isPhone then 13 else 17)
  center.ClipsDescendants = true
  local mark = center:FindFirstChild("Glyph_Compass")
  if mark and mark:IsA("Frame") then
   mark.Position = UDim2.fromOffset(if isPhone then -4 else -2, if isPhone then -4 else -2)
  end
  local textX = if isPhone then 30 else 37
  header.Position = UDim2.fromOffset(textX, if isPhone then 2 elseif isTouch then 4 else 0)
  header.Size = UDim2.new(1, -(textX + 5), 0, if isPhone then 11 else 14)
  header.TextSize = if isPhone then 7 else 8
  rankLabel.Position = UDim2.fromOffset(textX, if isPhone then 12 elseif isTouch then 16 else 11)
  rankLabel.Size = UDim2.new(1, -(textX + 5), 0, if isPhone then 14 else 16)
  rankLabel.FontFace = Ui.Fonts.Strong
  rankLabel.TextSize = if isPhone then 10 else 12
  rankLabel.TextTruncate = Enum.TextTruncate.AtEnd
  caption.Visible = false
  track.Position = UDim2.new(0, textX, 1, if isPhone then -5 else -7)
  track.Size = UDim2.new(1, -(textX + 6), 0, 3)
  tooltip.Visible = false
 end
 local cameraConn: RBXScriptConnection? = nil
 local function bindCamera()
  if cameraConn then cameraConn:Disconnect() end
  local camera = workspace.CurrentCamera
  if camera then cameraConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
  layout()
 end
 workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
 UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
 g:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 local function visibility()
  g.Enabled = playerGui:GetAttribute("NauticalModalOpen") ~= true and Players.LocalPlayer:GetAttribute("PhotoModeActive") ~= true
  if not g.Enabled then tooltip.Visible = false end
 end
 playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(visibility)
 Players.LocalPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(visibility)
 bindCamera()
 visibility()
end
return Hud
