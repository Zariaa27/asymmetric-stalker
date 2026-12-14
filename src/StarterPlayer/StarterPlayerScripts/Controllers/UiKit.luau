--!strict

-- Shared visual language for the client HUD: rounded cards, coloured accents,
-- and compact side-mounted controls that stay reachable on phones.

local UiKit = {}

UiKit.Palette = table.freeze({
	Background = Color3.fromRGB(16, 14, 22),
	Panel = Color3.fromRGB(28, 24, 36),
	PanelSoft = Color3.fromRGB(42, 36, 54),
	PanelRaised = Color3.fromRGB(56, 48, 70),
	Text = Color3.fromRGB(246, 242, 252),
	Muted = Color3.fromRGB(178, 170, 194),
	Accent = Color3.fromRGB(255, 178, 92),
	Warm = Color3.fromRGB(255, 206, 140),
	Danger = Color3.fromRGB(238, 78, 92),
	Hunter = Color3.fromRGB(238, 78, 92),
	Hider = Color3.fromRGB(88, 216, 194),
	Teal = Color3.fromRGB(88, 216, 194),
	Violet = Color3.fromRGB(162, 136, 255),
	Pink = Color3.fromRGB(255, 112, 168),
	Gold = Color3.fromRGB(255, 198, 96),
	Blue = Color3.fromRGB(106, 162, 255),
	Shadow = Color3.fromRGB(6, 4, 10),
})

function UiKit.corner(instance: Instance, radius: UDim): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = instance
	return corner
end

function UiKit.setCorner(instance: Instance, radius: UDim)
	local existing = instance:FindFirstChildOfClass("UICorner")
	if existing ~= nil then
		existing.CornerRadius = radius
	else
		UiKit.corner(instance, radius)
	end
end

function UiKit.stroke(
	instance: Instance,
	color: Color3,
	thickness: number,
	transparency: number?
): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
	return stroke
end

function UiKit.gradient(instance: Instance, from: Color3, to: Color3, rotation: number?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(from, to)
	gradient.Rotation = rotation or 90
	gradient.Parent = instance
	return gradient
end

function UiKit.padding(instance: Instance, padding: number): UIPadding
	local inset = Instance.new("UIPadding")
	inset.PaddingTop = UDim.new(0, padding)
	inset.PaddingBottom = UDim.new(0, padding)
	inset.PaddingLeft = UDim.new(0, padding)
	inset.PaddingRight = UDim.new(0, padding)
	inset.Parent = instance
	return inset
end

function UiKit.panel(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	anchor: Vector2?
): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Position = position
	panel.Size = size
	panel.AnchorPoint = anchor or Vector2.new(0, 0)
	panel.BackgroundColor3 = UiKit.Palette.Panel
	panel.BackgroundTransparency = 0.02
	panel.BorderSizePixel = 0
	panel.Parent = parent
	UiKit.corner(panel, UDim.new(0, 16))
	UiKit.stroke(panel, Color3.fromRGB(94, 78, 112), 1, 0.45)
	UiKit.gradient(panel, Color3.fromRGB(44, 38, 58), Color3.fromRGB(24, 20, 32), 90)
	return panel
end

function UiKit.label(
	parent: Instance,
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	color: Color3?,
	font: Enum.Font?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color or UiKit.Palette.Text
	label.TextScaled = true
	label.Font = font or Enum.Font.GothamBold
	label.Parent = parent
	return label
end

function UiKit.button(
	parent: Instance,
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	color: Color3,
	textColor: Color3?
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = color
	button.Text = text
	button.TextColor3 = textColor or UiKit.Palette.Text
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.BorderSizePixel = 0
	button.Parent = parent
	UiKit.corner(button, UDim.new(0, 12))
	UiKit.stroke(button, Color3.fromRGB(255, 255, 255), 1, 0.82)
	UiKit.gradient(
		button,
		color:Lerp(Color3.new(1, 1, 1), 0.18),
		color:Lerp(Color3.new(0, 0, 0), 0.22),
		90
	)
	return button
end

function UiKit.iconBadge(
	parent: Instance,
	glyph: string,
	color: Color3,
	size: number,
	position: UDim2?
): Frame
	local badge = Instance.new("Frame")
	badge.Name = "IconBadge"
	badge.Position = position or UDim2.fromOffset(0, 0)
	badge.Size = UDim2.fromOffset(size, size)
	badge.BackgroundColor3 = color
	badge.BorderSizePixel = 0
	badge.Parent = parent
	UiKit.corner(badge, UDim.new(1, 0))

	local icon = UiKit.label(badge, "Icon", glyph, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
	icon.TextColor3 = UiKit.Palette.Background
	icon.Font = Enum.Font.GothamBlack
	return badge
end

function UiKit.pill(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	background: Color3
): Frame
	local pill = Instance.new("Frame")
	pill.Name = name
	pill.Position = position
	pill.Size = size
	pill.BackgroundColor3 = background
	pill.BackgroundTransparency = 0.08
	pill.BorderSizePixel = 0
	pill.Parent = parent
	UiKit.corner(pill, UDim.new(1, 0))
	UiKit.stroke(pill, Color3.fromRGB(255, 255, 255), 1, 0.78)
	return pill
end

return UiKit
