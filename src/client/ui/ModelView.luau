-- Real 3D models inside a menu: heroes, bosses and small dioramas. Returns nil when a mesh does not exist yet.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Models = require(Shared.Models)
local HeroModels = require(Shared.models.HeroModels)
local Kit = require(script.Parent.Kit)

local ModelView = {}

-- Fetches meshes and textures in the background, so the first visit to a menu does not wait for them.
function ModelView.warm(keys: { string })
	local list = {}
	for _, key in keys do
		if Models.has(key) then
			table.insert(list, Models.clone(key))
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
	for _, model in list do
		model:Destroy()
	end
end

export type View = {
	yaw: number?, -- degrees the camera walks around the model, 0 = straight in front
	pitch: number?, -- degrees the camera looks down
	zoom: number?, -- above 1 comes closer than "just fits"
	aspect: number?, -- width / height of the frame, so wide models still fit
	rise: number?, -- moves the picture up, as share of the model height
}

local FOV = 28
local SKIN_AMBIENT = Color3.fromRGB(215, 215, 228)
local PATIENCE = 4 -- seconds before a model is shown even if its texture is still on the way

-- A mesh without its texture is a grey clay figure, so it stays hidden until everything arrived.
local function showWhenLoaded(viewport: ViewportFrame, model: Model)
	local goal = viewport.ImageTransparency
	viewport.ImageTransparency = 1
	local shown = false
	local function show()
		if not shown then
			shown = true
			TweenService:Create(viewport, TweenInfo.new(0.25), { ImageTransparency = goal }):Play()
		end
	end
	task.delay(PATIENCE, show)
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { model })
		show()
	end)
end

-- Puts `model` (facing -Z) in a transparent ViewportFrame that fits it. The camera turns, never the model, so
-- turning costs one property per frame.
function ModelView.create(props: Kit.Props, model: Model, view: View?): (ViewportFrame, (number) -> ())
	local v: View = view or {}
	local p: Kit.Props = {
		Name = "Model",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(132, 134, 158),
		LightColor = Color3.fromRGB(255, 236, 208),
		LightDirection = Vector3.new(-0.5, -0.8, 0.7),
	}
	for key, value in props do
		p[key] = value
	end
	local parent = p.Parent
	p.Parent = nil
	local viewport = Kit.make("ViewportFrame", p)
	local box, size = model:GetBoundingBox()
	local pitch = math.rad(v.pitch or 9)
	local tangent = math.tan(math.rad(FOV / 2))
	local tall = size.Y / 2 * math.cos(pitch) + size.Z / 2 * math.sin(pitch)
	local wide = math.max(size.X, size.Z * 0.8) / 2
	local distance = math.max(tall, wide / (v.aspect or 1)) / tangent / (v.zoom or 1) + size.Z / 2
	local focus = box.Position - Vector3.new(0, size.Y * (v.rise or 0), 0)
	local camera = Kit.make("Camera", { FieldOfView = FOV, Parent = viewport })
	local function turn(yaw: number)
		local angle = math.rad(yaw)
		local flat = math.cos(pitch)
		local offset = Vector3.new(math.sin(angle) * flat, math.sin(pitch), -math.cos(angle) * flat)
		camera.CFrame = CFrame.lookAt(focus + offset * distance, focus)
	end
	turn(v.yaw or 24)
	viewport.CurrentCamera = camera
	model.Parent = viewport
	viewport.Parent = parent
	showWhenLoaded(viewport, model)
	return viewport, turn
end

-- Slowly shows the model from both sides while the viewport is on screen.
function ModelView.sway(viewport: ViewportFrame, turn: (number) -> (), middle: number, reach: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local started = os.clock()
	local connection
	connection = RunService.PreRender:Connect(function()
		if not viewport:IsDescendantOf(game) then
			connection:Disconnect()
			return
		end
		turn(middle + math.sin((os.clock() - started) * 0.7) * reach)
	end)
end

-- A skin tints a SurfaceAppearance, which a ViewportFrame draws as bare grey clay. The plain texture with a tint
-- over the whole picture gives the same look.
local function takeSkinColor(model: Model): Color3?
	local color
	for _, item in model:GetDescendants() do
		if item:IsA("SurfaceAppearance") then
			color = item.Color:Lerp(Kit.colors.white, 0.3)
			item:Destroy()
		end
	end
	return color
end

local function tint(viewport: GuiObject)
	local color = viewport:GetAttribute("Tint")
	if color then
		local base = (viewport :: ViewportFrame).ImageColor3
		local mixed = Color3.new(base.R * color.R, base.G * color.G, base.B * color.B);
		(viewport :: ViewportFrame).ImageColor3 = mixed
	end
end

function ModelView.hero(
	props: Kit.Props,
	heroId: string,
	form: number,
	skinId: string?,
	view: View?
): (ViewportFrame?, ((number) -> ())?)
	-- A form whose mesh is missing borrows the look of the form before it.
	for attempt = form, 1, -1 do
		if Models.has(`hero/{heroId}/{attempt}`) then
			local ok, model = pcall(HeroModels.build, heroId, attempt, skinId)
			if ok then
				local color = takeSkinColor(model)
				local viewport, turn = ModelView.create(props, model, view)
				if color then
					-- A tint only takes light away, so these models get more of it.
					viewport.Ambient = SKIN_AMBIENT
					viewport:SetAttribute("Tint", color)
					tint(viewport)
				end
				return viewport, turn
			end
			warn(model)
		end
	end
	return nil, nil
end

function ModelView.monster(
	props: Kit.Props,
	monsterId: string,
	view: View?
): (ViewportFrame?, ((number) -> ())?)
	local key = "monster/" .. monsterId
	if not Models.has(key) then
		return nil, nil
	end
	return ModelView.create(props, Models.clone(key), view)
end

-- pieces = { { key, x, z, yaw, scale }, ... }. Only shown when every piece exists.
function ModelView.diorama(props: Kit.Props, pieces, view: View?): ViewportFrame?
	for _, piece in pieces do
		if not Models.has("prop/" .. piece[1]) then
			return nil
		end
	end
	local group = Instance.new("Model")
	for _, piece in pieces do
		local at = CFrame.new(piece[2], 0, piece[3]) * CFrame.Angles(0, math.rad(piece[4] or 0), 0)
		Models.place(group, piece[1], at, piece[5])
	end
	return (ModelView.create(props, group, view))
end

-- Keeps viewports alive while a screen rebuilds the frames around them: a model is cloned once, not per render.
-- Call park() before clearing the old frames and get() while building the new ones.
function ModelView.pool()
	local ready: { [string]: GuiObject } = {}
	local pool = {}
	function pool.park()
		for _, viewport in ready do
			viewport.Parent = nil
		end
	end
	function pool.hero(
		props: Kit.Props,
		heroId: string,
		form: number,
		skinId: string?,
		view: View?
	): GuiObject?
		local key = `{heroId}/{form}/{skinId or ""}/{props.Name or ""}`
		local viewport = ready[key]
		if viewport and viewport.Parent == nil then
			(viewport :: any).ImageColor3 = Kit.colors.white
			for name, value in props do
				(viewport :: any)[name] = value
			end
			tint(viewport)
			return viewport
		end
		local made = ModelView.hero(props, heroId, form, skinId, view)
		if made then
			ready[key] = made
		end
		return made
	end
	return pool
end

return ModelView
