local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")

local DRONE_SPEED = 50
local DRONE_VERTICAL_SPEED = 30
local DRONE_ACCELERATION = 6
local DRONE_DAMPING = 4
local CAMERA_DISTANCE = 12
local CAMERA_HEIGHT_OFFSET = 4
local CAMERA_LERP_SPEED = 8

local verticalSpeed = 0
local currentVelocity = Vector3.new()

local cameraYaw = 0
local cameraPitch = -10
local MOUSE_SENSITIVITY = 0.003

humanoid.AutoRotate = false
humanoid.PlatformStand = true

local function createDroneVisuals()
	local rotor = Instance.new("Part")
	rotor.Name = "Rotor"
	rotor.Size = Vector3.new(6, 0.5, 6)
	rotor.Shape = Enum.PartType.Cylinder
	rotor.BrickColor = BrickColor.new("Dark stone grey")
	rotor.Material = Enum.Material.Metal
	rotor.Anchored = false
	rotor.CanCollide = true
	rotor.Transparency = 0.2

	local weld = Instance.new("Weld")
	weld.Part0 = humanoidRootPart
	weld.Part1 = rotor
	weld.C0 = CFrame.new(0, 3, 0)
	weld.Parent = rotor

	rotor.Parent = character

	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(10, 0.2, 1)
	blade.Shape = Enum.PartType.Block
	blade.BrickColor = BrickColor.new("Light stone grey")
	blade.Material = Enum.Material.Metal
	blade.Anchored = false
	blade.CanCollide = false

	local bladeWeld = Instance.new("Weld")
	bladeWeld.Part0 = rotor
	bladeWeld.Part1 = blade
	bladeWeld.C0 = CFrame.new(0, 0.35, 0)
	bladeWeld.Parent = blade

	blade.Parent = character

	local blade2 = Instance.new("Part")
	blade2.Name = "Blade2"
	blade2.Size = Vector3.new(1, 0.2, 10)
	blade2.Shape = Enum.PartType.Block
	blade2.BrickColor = BrickColor.new("Light stone grey")
	blade2.Material = Enum.Material.Metal
	blade2.Anchored = false
	blade2.CanCollide = false

	local bladeWeld2 = Instance.new("Weld")
	bladeWeld2.Part0 = rotor
	bladeWeld2.Part1 = blade2
	bladeWeld2.C0 = CFrame.new(0, 0.35, 0)
	bladeWeld2.Parent = blade2

	blade2.Parent = character

	return rotor, blade, blade2
end

local rotor, blade, blade2 = createDroneVisuals()

for _, part in ipairs(character:GetDescendants()) do
	if part:IsA("BasePart") and part ~= humanoidRootPart then
		part.CanCollide = false
	end
end

local keysDown = {
	W = false,
	A = false,
	S = false,
	D = false,
	Space = false,
	LeftShift = false,
}

local function onInputBegan(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.W then
		keysDown.W = true
	elseif input.KeyCode == Enum.KeyCode.A then
		keysDown.A = true
	elseif input.KeyCode == Enum.KeyCode.S then
		keysDown.S = true
	elseif input.KeyCode == Enum.KeyCode.D then
		keysDown.D = true
	elseif input.KeyCode == Enum.KeyCode.Space then
		keysDown.Space = true
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		keysDown.LeftShift = true
	end
end

local function onInputEnded(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.W then
		keysDown.W = false
	elseif input.KeyCode == Enum.KeyCode.A then
		keysDown.A = false
	elseif input.KeyCode == Enum.KeyCode.S then
		keysDown.S = false
	elseif input.KeyCode == Enum.KeyCode.D then
		keysDown.D = false
	elseif input.KeyCode == Enum.KeyCode.Space then
		keysDown.Space = false
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		keysDown.LeftShift = false
	end
end

UserInputService.InputBegan:Connect(onInputBegan)
UserInputService.InputEnded:Connect(onInputEnded)

local function onInputChanged(input, gameProcessed)
	if gameProcessed then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		local delta = input.Delta
		cameraYaw = cameraYaw - delta.X * MOUSE_SENSITIVITY
		cameraPitch = cameraPitch - delta.Y * MOUSE_SENSITIVITY
		cameraPitch = math.clamp(cameraPitch, -80, 80)
	end
end

UserInputService.InputChanged:Connect(onInputChanged)

local camera = Workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable

local function onHeartbeat(deltaTime)
	if not character or not character.Parent then return end

	local cameraRotation = CFrame.Angles(0, cameraYaw, 0) * CFrame.Angles(math.rad(cameraPitch), 0, 0)

	local lookVector = cameraRotation.LookVector
	local rightVector = cameraRotation.RightVector
	local lookHorizontal = Vector3.new(lookVector.X, 0, lookVector.Z).Unit
	local rightHorizontal = Vector3.new(rightVector.X, 0, rightVector.Z).Unit

	local inputDirection = Vector3.new()
	if keysDown.W then
		inputDirection = inputDirection + lookHorizontal
	end
	if keysDown.S then
		inputDirection = inputDirection - lookHorizontal
	end
	if keysDown.D then
		inputDirection = inputDirection + rightHorizontal
	end
	if keysDown.A then
		inputDirection = inputDirection - rightHorizontal
	end

	if inputDirection.Magnitude > 0 then
		inputDirection = inputDirection.Unit
	end

	if keysDown.Space then
		verticalSpeed = DRONE_VERTICAL_SPEED
	elseif keysDown.LeftShift then
		verticalSpeed = -DRONE_VERTICAL_SPEED
	else
		verticalSpeed = verticalSpeed * (1 - DRONE_DAMPING * deltaTime)
		if math.abs(verticalSpeed) < 0.5 then
			verticalSpeed = 0
		end
	end

	local targetVelocity = inputDirection * DRONE_SPEED
	targetVelocity = targetVelocity + Vector3.new(0, verticalSpeed, 0)

	currentVelocity = currentVelocity:Lerp(targetVelocity, DRONE_ACCELERATION * deltaTime)

	humanoidRootPart.Velocity = currentVelocity
	humanoidRootPart.AssemblyLinearVelocity = currentVelocity

	if inputDirection.Magnitude > 0.1 then
		local targetLook = Vector3.new(inputDirection.X, 0, inputDirection.Z).Unit
		local currentLook = humanoidRootPart.CFrame.LookVector
		local newLook = currentLook:Lerp(targetLook, 8 * deltaTime).Unit
		humanoidRootPart.CFrame = CFrame.new(humanoidRootPart.Position, humanoidRootPart.Position + newLook)
	end

	if rotor then
		rotor.CFrame = rotor.CFrame * CFrame.Angles(0, 20 * deltaTime, 0)
	end

	local dronePosition = humanoidRootPart.Position

	local offsetDirection = cameraRotation.LookVector
	local cameraPosition = dronePosition - offsetDirection * CAMERA_DISTANCE + Vector3.new(0, CAMERA_HEIGHT_OFFSET, 0)

	local lookAtPosition = dronePosition + Vector3.new(0, 2, 0)
	local targetCameraCFrame = CFrame.new(cameraPosition, lookAtPosition)

	local currentCameraCFrame = camera.CFrame
	camera.CFrame = currentCameraCFrame:Lerp(targetCameraCFrame, CAMERA_LERP_SPEED * deltaTime)
end

local heartbeatConnection = RunService.Heartbeat:Connect(onHeartbeat)

local function onCharacterAdded(newCharacter)
	if heartbeatConnection then
		heartbeatConnection:Disconnect()
	end

	character = newCharacter
	humanoidRootPart = character:WaitForChild("HumanoidRootPart")
	humanoid = character:WaitForChild("Humanoid")

	humanoid.AutoRotate = false
	humanoid.PlatformStand = true

	rotor, blade, blade2 = createDroneVisuals()

	currentVelocity = Vector3.new()
	verticalSpeed = 0

	heartbeatConnection = RunService.Heartbeat:Connect(onHeartbeat)
end

player.CharacterAdded:Connect(onCharacterAdded)