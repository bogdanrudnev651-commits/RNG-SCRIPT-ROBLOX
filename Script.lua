-- =====================================================================
-- NEXUS // HUB — ПОЛНАЯ МОДУЛЬНАЯ СБОРКА
-- Оглавление модулей:
--   [МОДУЛЬ 1]    Сервисы, очистка старого UI и конфигурация темы
--   [МОДУЛЬ 2]    Данные 14 миров и глобальное состояние
--   [МОДУЛЬ 3]    Утилиты (тикеты, пороги, центры объектов, телепорт)
--   [МОДУЛЬ 4]    Защита и оптимизация (Anti-AFK, Anti-Knockback, NoClip, FPS Boost)
--   [МОДУЛЬ 5]    Навигация и отрисовка пути (Pathfinding + визуализация)
--   [МОДУЛЬ 6]    Сбор тикетов — Умная Lookahead-цепочка (T1 -> T2) + скорость
--   [МОДУЛЬ 7]    Логика крутилок (занятость, поиск, проход)
--   [МОДУЛЬ 8]    Авто-экипировка, способности, Rebirth и переход по эрам
--   [МОДУЛЬ 9]    Главные циклы фарма (World Farm, Mega Farm, Tix Farm)
--   [МОДУЛЬ 10]   Интерфейс (GUI, вкладки, тумблеры, перетаскивание)
--   [МОДУЛЬ 10.1] Определение устройства (ПК / Телефон) и мобильный тоггл
-- =====================================================================


-- =====================================================================
-- [МОДУЛЬ 1] СЕРВИСЫ, ОЧИСТКА СТАРОГО UI И КОНФИГУРАЦИЯ ТЕМЫ
-- =====================================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local MY_USER_ID = player.UserId
local playerGui = player:WaitForChild("PlayerGui")

if playerGui:FindFirstChild("CleanFarmUI") then
	playerGui.CleanFarmUI:Destroy()
end

if workspace:FindFirstChild("TixPathVisuals") then
	workspace.TixPathVisuals:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CleanFarmUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local THEME = {
	BgMain        = Color3.fromRGB(19, 21, 28),
	HeaderBg      = Color3.fromRGB(25, 28, 38),
	PanelBg       = Color3.fromRGB(23, 26, 35),
	CardBg        = Color3.fromRGB(30, 34, 46),
	SubCardBg     = Color3.fromRGB(25, 28, 39),
	BadgeBg       = Color3.fromRGB(39, 44, 60),
	StrokeDefault = Color3.fromRGB(50, 56, 76),
	AccentCyan    = Color3.fromRGB(0, 200, 255),
	AccentPurple  = Color3.fromRGB(125, 85, 255),
	TextMain      = Color3.fromRGB(238, 242, 252),
	TextMuted     = Color3.fromRGB(165, 173, 195),
	SwitchOn      = Color3.fromRGB(0, 205, 135),
	SwitchOff     = Color3.fromRGB(65, 71, 92),
	Danger        = Color3.fromRGB(215, 65, 75),
}

local ACCENT_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, THEME.AccentCyan),
	ColorSequenceKeypoint.new(1, THEME.AccentPurple),
})


-- =====================================================================
-- [МОДУЛЬ 2] ДАННЫЕ 14 МИРОВ И ГЛОБАЛЬНОЕ СОСТОЯНИЕ
-- =====================================================================
local WORLDS_DATA = {
	{ era = 1,  name = "Stone Age",   prefixes = { "StoneAgeRoll" },          nextGate = "BronzeAgeGate",   icon = "🔥" },
	{ era = 2,  name = "Bronze Age",  prefixes = { "BronzeAgeRoll" },         nextGate = "RomanEraGate",    icon = "⚔️" },
	{ era = 3,  name = "Roman Era",   prefixes = { "RomanEraRoll" },          nextGate = "MedievalGate",    icon = "🏛️" },
	{ era = 4,  name = "Medieval",    prefixes = { "MedievalRoll" },          nextGate = "RenaissanceGate", icon = "🏰" },
	{ era = 5,  name = "Renaissance", prefixes = { "RenaissanceRoll" },       nextGate = "PiratesGate",     icon = "🎨" },
	{ era = 6,  name = "Pirates",     prefixes = { "PiratesRoll" },           nextGate = "ModernGate",      icon = "🏴‍☠️" },
	{ era = 7,  name = "Modern",      prefixes = { "ModernRoll" },            nextGate = "FutureGate",      icon = "🏙️" },
	{ era = 8,  name = "Future",      prefixes = { "FutureRoll" },            nextGate = "CosmosGate",      icon = "🚀" },
	{ era = 9,  name = "Cosmos",      prefixes = { "CosmosRoll" },            nextGate = "NebulonGate",     icon = "🌌" },
	{ era = 10, name = "Nebulon",     prefixes = { "NebulonRoll" },           nextGate = "AX11Gate",        icon = "🪐" },
	{ era = 11, name = "AX-11",       prefixes = { "AX11Roll", "AX-11Roll" }, nextGate = "InfernoGate",     icon = "🤖" },
	{ era = 12, name = "Inferno",     prefixes = { "InfernoRoll" },           nextGate = "ElysiumGate",     icon = "🌋" },
	{ era = 13, name = "Elysium",     prefixes = { "ElysiumRoll" },           nextGate = "ZenithGate",      icon = "✨" },
	{ era = 14, name = "Zenith",      prefixes = { "ZenithRoll" },            nextGate = nil,               icon = "👑" },
}

-- Состояние задач
local activeTaskName = nil
local farmSessionId = 0
local exclusiveToggleSetters = {}
local tixShowPathEnabled = false

-- Настройки скорости при сборе тикетов ("Стандарт" / Ползунок / Ручной ввод)
local TIX_SPEED_MIN_SLIDER = 16
local TIX_SPEED_MAX_SLIDER = 100
local tixCustomWalkSpeed = nil -- nil означает режим "Стандарт"
local tixSpeedActive = false
local capturedDefaultWalkSpeed = 16

-- Настройки Mega Auto Farm и авто-пополнения тикетов
local megaWalkMode = false
local megaShowPath = false
local lastEraTeleportTime = 0
local ERA_TELEPORT_COOLDOWN = 21

local autoTixRefillEnabled = false
local minTixThreshold = 3
local targetTixAmount = 50
local isRefillingTixNow = false

-- Фоновые автоматизации
local autoBestWeaponEnabled = false
local autoBestArmourEnabled = false
local autoArmourAbilityEnabled = false
local autoRebirthEnabled = false
local antiAfkEnabled = false
local antiKnockbackEnabled = false
local noclipEnabled = false
local noclipSavedCollide = {}

-- Кэш проверок и надетой экипировки
local lastEquipProgressSig = { BestWeapon = "", BestArmour = "" }
local lastEquipCheckTime = { BestWeapon = 0, BestArmour = 0 }
local lastEquippedCache = { Weapon = nil, Armour = nil }
local lastRebirthSig = ""
local lastRebirthCheckTime = 0

-- Состояние окна
local isMinimized = false
local savedHeight = 275
local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Индивидуальные настройки миров
local worldSettings = {}
for _, world in ipairs(WORLDS_DATA) do
	worldSettings[world.name] = {
		walkMode = false,
		showPath = false
	}
end


-- =====================================================================
-- [МОДУЛЬ 3] УТИЛИТЫ (ТИКЕТЫ, ПОРОГИ, ЦЕНТРЫ ОБЪЕКТОВ, ТЕЛЕПОРТ)
-- =====================================================================
local function getCurrentTix()
	local ls = player:FindFirstChild("leaderstats")
	local tixObj = ls and ls:FindFirstChild("Tix")
	if tixObj and (tixObj:IsA("IntValue") or tixObj:IsA("NumberValue")) then
		return tonumber(tixObj.Value) or 0
	end
	return 0
end

local function shouldRefillTix()
	if not autoTixRefillEnabled then
		isRefillingTixNow = false
		return false
	end

	local curTix = getCurrentTix()
	local safeMin = math.max(1, minTixThreshold)
	local safeTarget = math.max(safeMin, targetTixAmount)

	if isRefillingTixNow then
		if curTix >= safeTarget then
			isRefillingTixNow = false
			return false
		end
		return true
	else
		if curTix < safeMin then
			isRefillingTixNow = true
			return true
		end
		return false
	end
end

local function escapePattern(str)
	return (str:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

local function getTargetCenter(targetInstance)
	if not targetInstance then return nil end
	if targetInstance:IsA("Model") then
		return targetInstance:GetBoundingBox()
	elseif targetInstance:IsA("BasePart") then
		return targetInstance.CFrame
	end
	return nil
end

local function teleportToTarget(targetInstance, yOffset, skipIfAlreadyOnTarget)
	local centerCFrame = getTargetCenter(targetInstance)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")

	if centerCFrame and rootPart and player.UserId == MY_USER_ID then
		if skipIfAlreadyOnTarget then
			local flatDist = Vector2.new(rootPart.Position.X - centerCFrame.Position.X, rootPart.Position.Z - centerCFrame.Position.Z).Magnitude
			local heightDiff = math.abs(rootPart.Position.Y - centerCFrame.Position.Y)
			if flatDist <= 5.5 and heightDiff <= 8 then
				return false
			end
		end
		rootPart.CFrame = centerCFrame + Vector3.new(0, yOffset or 0, 0)
		return true
	end
	return false
end

local function fireGuiButton(btn)
	if not btn or not btn:IsA("GuiButton") then return end
	if getconnections then
		pcall(function()
			for _, conn in ipairs(getconnections(btn.MouseButton1Click)) do
				conn:Fire()
			end
			for _, conn in ipairs(getconnections(btn.Activated)) do
				conn:Fire()
			end
		end)
	end
end


-- =====================================================================
-- [МОДУЛЬ 4] ЗАЩИТА И ОПТИМИЗАЦИЯ (ANTI-AFK, ANTI-KB, NOCLIP, FPS BOOST)
-- =====================================================================
local antiAfkConnection = player.Idled:Connect(function()
	if antiAfkEnabled and screenGui and screenGui.Parent then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new(0, 0))
		end)
	end
end)

local antiKbConnection = RunService.Heartbeat:Connect(function()
	if not antiKnockbackEnabled or not screenGui or not screenGui.Parent then return end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then return end

	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.FallingDown or state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end

	for _, child in ipairs(rootPart:GetChildren()) do
		if child:IsA("BodyVelocity") or child:IsA("LinearVelocity") or child:IsA("BodyForce") or child:IsA("VectorForce") then
			child:Destroy()
		end
	end

	local vel = rootPart.AssemblyLinearVelocity
	local horizSpeed = Vector2.new(vel.X, vel.Z).Magnitude
	local maxAllowedSpeed = math.max(16, humanoid.WalkSpeed) + 10

	if horizSpeed > maxAllowedSpeed then
		local ratio = maxAllowedSpeed / horizSpeed
		rootPart.AssemblyLinearVelocity = Vector3.new(vel.X * ratio, vel.Y, vel.Z * ratio)
	end
end)

local function restoreCharacterCollide()
	for part, wasCollidable in pairs(noclipSavedCollide) do
		if part and part.Parent and part:IsA("BasePart") then
			part.CanCollide = wasCollidable
		end
	end
	table.clear(noclipSavedCollide)
end

local noclipConnection = RunService.Stepped:Connect(function()
	if not noclipEnabled or not screenGui or not screenGui.Parent then return end
	local character = player.Character
	if not character then return end

	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			if noclipSavedCollide[part] == nil then
				noclipSavedCollide[part] = part.CanCollide
			end
			if part.CanCollide then
				part.CanCollide = false
			end
		end
	end
end)

local function applyFpsBoost(enable)
	pcall(function()
		Lighting.GlobalShadows = not enable
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
				obj.Enabled = not enable
			end
		end
	end)
end


-- =====================================================================
-- [МОДУЛЬ 5] НАВИГАЦИЯ И ОТРИСОВКА ПУТИ (PATHFINDING + ВИЗУАЛ)
-- =====================================================================
local pathFolder = Instance.new("Folder")
pathFolder.Name = "TixPathVisuals"
pathFolder.Parent = workspace

local function clearPathVisuals()
	pathFolder:ClearAllChildren()
end

local function computePathWaypoints(fromPos, toPos)
	local path = PathfindingService:CreatePath({
		AgentRadius = 2.5,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 4
	})

	local ok = pcall(function()
		path:ComputeAsync(fromPos, toPos)
	end)

	if ok and path.Status == Enum.PathStatus.Success then
		return path:GetWaypoints(), true
	end

	return {
		PathWaypoint.new(fromPos, Enum.PathWaypointAction.Walk),
		PathWaypoint.new(toPos, Enum.PathWaypointAction.Jump)
	}, false
end

local function renderPathVisuals(waypoints, startIndex, isVisible)
	clearPathVisuals()
	if not isVisible or not waypoints or #waypoints < 2 then return end

	local prevAttachment = nil
	local fromIdx = math.max(1, startIndex or 1)

	for i = fromIdx, #waypoints do
		local wp = waypoints[i]
		local node = Instance.new("Part")
		node.Name = "PathNode_" .. i
		node.Shape = Enum.PartType.Ball
		node.Size = (i == #waypoints) and Vector3.new(1.1, 1.1, 1.1) or Vector3.new(0.55, 0.55, 0.55)
		node.Position = wp.Position + Vector3.new(0, 0.4, 0)
		node.Anchored = true
		node.CanCollide = false
		node.CanQuery = false
		node.CanTouch = false
		node.Material = Enum.Material.Neon

		if i == #waypoints then
			node.Color = THEME.SwitchOn
		elseif wp.Action == Enum.PathWaypointAction.Jump then
			node.Color = Color3.fromRGB(255, 200, 50)
		else
			node.Color = THEME.AccentCyan
		end

		node.Parent = pathFolder

		local att = Instance.new("Attachment")
		att.Parent = node

		if prevAttachment then
			local beam = Instance.new("Beam")
			beam.Attachment0 = prevAttachment
			beam.Attachment1 = att
			beam.Width0 = 0.22
			beam.Width1 = 0.22
			beam.FaceCamera = true
			beam.Color = ColorSequence.new(THEME.AccentCyan, THEME.AccentPurple)
			beam.LightEmission = 1
			beam.Transparency = NumberSequence.new(0.15)
			beam.Parent = node
		end

		prevAttachment = att
	end
end

local function renderChainVisuals(activeWaypoints, activeIdx, nextWaypoints, isVisible)
	clearPathVisuals()
	if not isVisible then return end

	local function drawSegment(waypoints, startIdx, colorMain, colorEnd, prefixName)
		if not waypoints or #waypoints < 2 then return end
		local prevAtt = nil
		local fromIndex = math.max(1, startIdx or 1)

		for i = fromIndex, #waypoints do
			local wp = waypoints[i]
			local node = Instance.new("Part")
			node.Name = prefixName .. "_" .. i
			node.Shape = Enum.PartType.Ball
			node.Size = (i == #waypoints) and Vector3.new(1.05, 1.05, 1.05) or Vector3.new(0.5, 0.5, 0.5)
			node.Position = wp.Position + Vector3.new(0, 0.4, 0)
			node.Anchored = true
			node.CanCollide = false
			node.CanQuery = false
			node.CanTouch = false
			node.Material = Enum.Material.Neon

			if i == #waypoints then
				node.Color = colorEnd
			elseif wp.Action == Enum.PathWaypointAction.Jump then
				node.Color = Color3.fromRGB(255, 200, 50)
			else
				node.Color = colorMain
			end

			node.Parent = pathFolder

			local att = Instance.new("Attachment")
			att.Parent = node

			if prevAtt then
				local beam = Instance.new("Beam")
				beam.Attachment0 = prevAtt
				beam.Attachment1 = att
				beam.Width0 = 0.2
				beam.Width1 = 0.2
				beam.FaceCamera = true
				beam.Color = ColorSequence.new(colorMain, colorEnd)
				beam.LightEmission = 1
				beam.Transparency = NumberSequence.new(0.15)
				beam.Parent = node
			end

			prevAtt = att
		end
	end

	drawSegment(activeWaypoints, activeIdx, THEME.AccentCyan, THEME.SwitchOn, "ActiveNode")
	if nextWaypoints and #nextWaypoints >= 2 then
		drawSegment(nextWaypoints, 1, THEME.AccentPurple, Color3.fromRGB(255, 170, 0), "NextNode")
	end
end

local function findClosestAheadIndex(waypoints, currentIndex, rootPosition)
	local bestIdx = currentIndex
	local bestDist = math.huge

	for idx = currentIndex, #waypoints do
		local dist = Vector2.new(waypoints[idx].Position.X - rootPosition.X, waypoints[idx].Position.Z - rootPosition.Z).Magnitude
		if dist < bestDist then
			bestDist = dist
			bestIdx = idx
		end
	end

	if bestDist <= 3.0 and bestIdx < #waypoints then
		bestIdx += 1
	end

	return bestIdx
end

local function walkAlongPath(targetInstance, targetPos, expectedTaskName, currentSession, getShowPathFunc, abortConditionFunc)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then return false end

	local path = PathfindingService:CreatePath({
		AgentRadius = 2.5,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 4
	})

	local success = pcall(function()
		path:ComputeAsync(rootPart.Position, targetPos)
	end)

	if success and path.Status == Enum.PathStatus.Success then
		local waypoints = path:GetWaypoints()
		local currentIdx = 2
		renderPathVisuals(waypoints, currentIdx, getShowPathFunc())

		while currentIdx <= #waypoints do
			if activeTaskName ~= expectedTaskName
				or farmSessionId ~= currentSession
				or not screenGui.Parent
				or (targetInstance and targetInstance.Parent == nil)
				or (abortConditionFunc and abortConditionFunc())
			then
				clearPathVisuals()
				return false
			end

			character = player.Character
			rootPart = character and character:FindFirstChild("HumanoidRootPart")
			humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not rootPart or not humanoid then
				clearPathVisuals()
				return false
			end

			local wp = waypoints[currentIdx]
			if wp.Action == Enum.PathWaypointAction.Jump then
				humanoid.Jump = true
			end

			local wpTimer = 0
			local totalWpTime = 0
			local lastPos = rootPart.Position
			local advancedToNext = false

			while activeTaskName == expectedTaskName
				and farmSessionId == currentSession
				and screenGui.Parent
				and (not targetInstance or targetInstance.Parent ~= nil)
				and (not abortConditionFunc or not abortConditionFunc())
			do
				character = player.Character
				rootPart = character and character:FindFirstChild("HumanoidRootPart")
				humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not rootPart or not humanoid then
					clearPathVisuals()
					return false
				end

				local newIdx = findClosestAheadIndex(waypoints, currentIdx, rootPart.Position)
				if newIdx > currentIdx then
					currentIdx = newIdx
					renderPathVisuals(waypoints, currentIdx, getShowPathFunc())
					advancedToNext = true
					break
				end

				local flatDist = Vector2.new(wp.Position.X - rootPart.Position.X, wp.Position.Z - rootPart.Position.Z).Magnitude
				if flatDist <= 2.8 then
					currentIdx += 1
					renderPathVisuals(waypoints, currentIdx, getShowPathFunc())
					advancedToNext = true
					break
				end

				humanoid:MoveTo(wp.Position)

				wpTimer += 0.1
				totalWpTime += 0.1

				if wpTimer >= 0.4 then
					if (rootPart.Position - lastPos).Magnitude < 0.4 then
						humanoid.Jump = true
					end
					lastPos = rootPart.Position
					wpTimer = 0
				end

				if totalWpTime > 2.5 then
					clearPathVisuals()
					return false
				end

				task.wait(0.1)
			end

			if not advancedToNext then
				break
			end
		end

		clearPathVisuals()
		return true
	else
		clearPathVisuals()
		humanoid.Jump = true
		humanoid:MoveTo(targetPos)
		task.wait(0.5)
		return false
	end
end


-- =====================================================================
-- [МОДУЛЬ 6] СБОР ТИКЕТОВ — УМНАЯ LOOKAHEAD-ЦЕПОЧКА (T1 -> T2) + СКОРОСТЬ
-- =====================================================================
local CHAIN_REACH_RADIUS = 3.2
local CHAIN_WAYPOINT_RADIUS = 2.8
local TIX_CLUSTER_RADIUS = 18
local TIX_CLUSTER_BONUS_PER_ITEM = 6.0
local TIX_FAR_PENALTY_WEIGHT = 1.45
local MAX_STALE_NEXT_DIST = 32

local function captureBaseWalkSpeed(humanoid)
	if not humanoid then return end
	if not tixSpeedActive and humanoid.WalkSpeed > 0 then
		capturedDefaultWalkSpeed = humanoid.WalkSpeed
	end
end

local function applyTixWalkSpeed(humanoid)
	if not humanoid then return end
	if tixCustomWalkSpeed == nil then
		if tixSpeedActive then
			pcall(function()
				humanoid.WalkSpeed = capturedDefaultWalkSpeed
			end)
			tixSpeedActive = false
		end
		return
	end

	local targetSpd = math.clamp(tonumber(tixCustomWalkSpeed) or capturedDefaultWalkSpeed, 1, 500)
	tixSpeedActive = true
	if math.abs(humanoid.WalkSpeed - targetSpd) > 0.1 then
		pcall(function()
			humanoid.WalkSpeed = targetSpd
		end)
	end
end

local function restoreDefaultWalkSpeed()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and tixSpeedActive then
		pcall(function()
			hum.WalkSpeed = capturedDefaultWalkSpeed
		end)
	end
	tixSpeedActive = false
end

local function isValidTixItem(item, skipTable)
	if not item or not item.Parent or item.Name ~= "TixPickup" then
		return false
	end
	if not (item:IsA("BasePart") or item:IsA("Model")) then
		return false
	end
	local skipUntil = skipTable[item]
	if skipUntil and os.clock() < skipUntil then
		return false
	end
	return true
end

local function getAllValidTixCandidates(skipTable, excludeInstance)
	local folder = workspace:FindFirstChild("TixPickups")
	if not folder then return {} end

	local candidates = {}
	for _, item in ipairs(folder:GetChildren()) do
		if item ~= excludeInstance and isValidTixItem(item, skipTable) then
			local cf = getTargetCenter(item)
			if cf then
				table.insert(candidates, {
					instance = item,
					pos = cf.Position
				})
			end
		end
	end
	return candidates
end

local function findNearestCandidate(candidates, originPos, maxDist)
	local bestItem = nil
	local bestDist = maxDist or math.huge

	for _, cand in ipairs(candidates) do
		if cand.instance and cand.instance.Parent then
			local d = (cand.pos - originPos).Magnitude
			if d < bestDist then
				bestDist = d
				bestItem = cand
			end
		end
	end

	return bestItem, bestDist
end

local function pickTwoNextTixTargets(rootPos, skipTable, excludeInstance)
	local candidates = getAllValidTixCandidates(skipTable, excludeInstance)
	if #candidates == 0 then
		return nil, nil
	end

	if #candidates == 1 then
		return candidates[1], nil
	end

	local bestScore = math.huge
	local bestFirst = nil
	local bestSecond = nil

	for i, candA in ipairs(candidates) do
		local distFromPlayer = (candA.pos - rootPos).Magnitude

		local nearbyCount = 0
		local nearestNeighbor = nil
		local nearestNeighborDist = math.huge

		for j, candB in ipairs(candidates) do
			if i ~= j then
				local dAB = (candB.pos - candA.pos).Magnitude
				if dAB <= TIX_CLUSTER_RADIUS then
					nearbyCount += 1
				end
				if dAB < nearestNeighborDist then
					nearestNeighborDist = dAB
					nearestNeighbor = candB
				end
			end
		end

		local clusterDiscount = math.min(nearbyCount * TIX_CLUSTER_BONUS_PER_ITEM, distFromPlayer * 0.55)
		local score = (distFromPlayer * TIX_FAR_PENALTY_WEIGHT) + nearestNeighborDist - clusterDiscount

		if score < bestScore then
			bestScore = score
			bestFirst = candA
			bestSecond = nearestNeighbor
		end
	end

	return bestFirst, bestSecond
end

local function runContinuousTixChain(expectedTaskName, currentSession, skipTable, abortFunc, showPathGetter)
	local pendingNextGoal = nil
	local lastSkippedItem = nil

	while activeTaskName == expectedTaskName
		and farmSessionId == currentSession
		and screenGui.Parent
		and not (abortFunc and abortFunc())
	do
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not rootPart or not humanoid then
			task.wait(0.2)
			continue
		end

		captureBaseWalkSpeed(humanoid)
		if expectedTaskName == "AutoCollectTix" then
			applyTixWalkSpeed(humanoid)
		end

		local speedFactor = (expectedTaskName == "AutoCollectTix" and tixCustomWalkSpeed ~= nil)
			and math.clamp(tixCustomWalkSpeed / math.max(1, capturedDefaultWalkSpeed), 1, 10)
			or 1
		local reachRadius = CHAIN_REACH_RADIUS * math.sqrt(speedFactor)
		local wpRadius = CHAIN_WAYPOINT_RADIUS * math.sqrt(speedFactor)

		local currentGoal = nil
		local plannedFollowUp = nil

		local freshCandidates = getAllValidTixCandidates(skipTable, nil)
		local immediateNearby = findNearestCandidate(freshCandidates, rootPart.Position, 11)

		if immediateNearby then
			local nextIsFar = (not pendingNextGoal)
				or (not pendingNextGoal.target)
				or (not pendingNextGoal.target.pos)
				or ((pendingNextGoal.target.pos - rootPart.Position).Magnitude > MAX_STALE_NEXT_DIST)

			if nextIsFar or (pendingNextGoal.target.instance == immediateNearby.instance) then
				pendingNextGoal = nil
				local wpImmediate = computePathWaypoints(rootPart.Position, immediateNearby.pos)
				currentGoal = {
					target = immediateNearby,
					waypoints = wpImmediate
				}
			end
		end

		if not currentGoal
			and pendingNextGoal
			and pendingNextGoal.ready
			and pendingNextGoal.target
			and isValidTixItem(pendingNextGoal.target.instance, skipTable)
		then
			local freshCF = getTargetCenter(pendingNextGoal.target.instance)
			if freshCF and (freshCF.Position - rootPart.Position).Magnitude <= MAX_STALE_NEXT_DIST then
				currentGoal = {
					target = {
						instance = pendingNextGoal.target.instance,
						pos = freshCF.Position
					},
					waypoints = pendingNextGoal.waypoints
				}
			end
		end
		pendingNextGoal = nil

		if not currentGoal then
			local t1, t2 = pickTwoNextTixTargets(rootPart.Position, skipTable, lastSkippedItem)
			if not t1 then
				clearPathVisuals()
				task.wait(0.15)
				continue
			end

			local wp1 = computePathWaypoints(rootPart.Position, t1.pos)
			currentGoal = {
				target = t1,
				waypoints = wp1
			}
			plannedFollowUp = t2
		else
			local _, nextAfterT1 = pickTwoNextTixTargets(currentGoal.target.pos, skipTable, currentGoal.target.instance)
			plannedFollowUp = nextAfterT1
		end

		local precomputeToken = tostring(os.clock()) .. "_" .. tostring(math.random(1, 999999))
		local activePrecomputeToken = precomputeToken
		if plannedFollowUp then
			local t1Pos = currentGoal.target.pos
			local t2Target = plannedFollowUp
			task.spawn(function()
				local wp2 = computePathWaypoints(t1Pos, t2Target.pos)
				if activePrecomputeToken == precomputeToken
					and activeTaskName == expectedTaskName
					and farmSessionId == currentSession
					and isValidTixItem(t2Target.instance, skipTable)
				then
					pendingNextGoal = {
						target = t2Target,
						waypoints = wp2,
						ready = true
					}
				end
			end)
		end

		local waypoints = currentGoal.waypoints
		local wpIdx = (#waypoints >= 2) and 2 or 1
		local stuckTimer = 0
		local totalMoveTimer = 0
		local lastCheckPos = rootPart.Position
		local reachedT1 = false

		while activeTaskName == expectedTaskName
			and farmSessionId == currentSession
			and screenGui.Parent
			and not (abortFunc and abortFunc())
		do
			character = player.Character
			rootPart = character and character:FindFirstChild("HumanoidRootPart")
			humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not rootPart or not humanoid then
				break
			end

			if expectedTaskName == "AutoCollectTix" then
				applyTixWalkSpeed(humanoid)
			end

			local targetCF = getTargetCenter(currentGoal.target.instance)
			if not targetCF or not currentGoal.target.instance.Parent then
				reachedT1 = true
				break
			end

			local liveTargetPos = targetCF.Position
			if (liveTargetPos - rootPart.Position).Magnitude <= reachRadius then
				reachedT1 = true
				break
			end

			for i = wpIdx, #waypoints do
				local d = Vector2.new(waypoints[i].Position.X - rootPart.Position.X, waypoints[i].Position.Z - rootPart.Position.Z).Magnitude
				if d <= wpRadius and i < #waypoints then
					wpIdx = i + 1
				end
			end

			local nextWp = (wpIdx <= #waypoints) and waypoints[wpIdx].Position or liveTargetPos
			if wpIdx <= #waypoints and waypoints[wpIdx].Action == Enum.PathWaypointAction.Jump then
				humanoid.Jump = true
			end

			local nextWpDist = Vector2.new(nextWp.X - rootPart.Position.X, nextWp.Z - rootPart.Position.Z).Magnitude
			if nextWpDist <= wpRadius and wpIdx < #waypoints then
				wpIdx += 1
				nextWp = waypoints[wpIdx].Position
			end

			humanoid:MoveTo(nextWp)

			local nextWpPreview = (pendingNextGoal and pendingNextGoal.ready) and pendingNextGoal.waypoints or nil
			local showPath = showPathGetter and showPathGetter() or tixShowPathEnabled
			renderChainVisuals(waypoints, wpIdx, nextWpPreview, showPath)

			stuckTimer += 0.05
			totalMoveTimer += 0.05

			if stuckTimer >= 0.4 then
				if (rootPart.Position - lastCheckPos).Magnitude < 0.45 then
					humanoid.Jump = true
				end
				lastCheckPos = rootPart.Position
				stuckTimer = 0
			end

			if totalMoveTimer > 3.0 then
				activePrecomputeToken = nil
				pendingNextGoal = nil
				skipTable[currentGoal.target.instance] = os.clock() + 3.5
				lastSkippedItem = currentGoal.target.instance
				break
			end

			task.wait(0.05)
		end

		if reachedT1 then
			skipTable[currentGoal.target.instance] = os.clock() + 1.2
			lastSkippedItem = nil
		end
	end

	clearPathVisuals()
	if expectedTaskName == "AutoCollectTix" then
		restoreDefaultWalkSpeed()
	end
end


-- =====================================================================
-- [МОДУЛЬ 7] ЛОГИКА КРУТИЛОК (ЗАНЯТОСТЬ, ПОИСК, ПРОХОД)
-- =====================================================================
local function isMachineBusyByOther(machineInstance)
	if not machineInstance or not machineInstance.Parent then
		return true
	end

	local rollJson = machineInstance:GetAttribute("Roll")
	if type(rollJson) == "string" and rollJson ~= "" then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(rollJson)
		end)
		if ok and type(data) == "table" then
			local ownerId = tonumber(data.u)
			if ownerId and ownerId ~= MY_USER_ID then
				local startTime = tonumber(data.t) or 0
				local duration = (tonumber(data.b) or 1.8) + (tonumber(data.e) or 0.3) + (tonumber(data.r) or 1.5)
				local nowServer = workspace:GetServerTimeNow()
				if nowServer <= (startTime + duration + 0.5) then
					return true
				end
			end
		end
	end

	local centerCF = getTargetCenter(machineInstance)
	if centerCF then
		local machinePos = centerCF.Position
		for _, otherPlr in ipairs(Players:GetPlayers()) do
			if otherPlr ~= player and otherPlr.Character then
				local otherRoot = otherPlr.Character:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local flatDist = Vector2.new(otherRoot.Position.X - machinePos.X, otherRoot.Position.Z - machinePos.Z).Magnitude
					local heightDiff = math.abs(otherRoot.Position.Y - machinePos.Y)
					if flatDist <= 8.5 and heightDiff <= 10 then
						return true
					end
				end
			end
		end
	end

	return false
end

local function getWorldRollMachines(worldData)
	local found = {}
	local seenIndices = {}
	local searchRoot = workspace:FindFirstChild("RollMachines") or workspace

	for _, obj in ipairs(searchRoot:GetDescendants()) do
		if obj:IsA("Model") or obj:IsA("BasePart") then
			local objName = obj.Name
			local lowerName = objName:lower()
			if not lowerName:find("tower") and not lowerName:find("corner") and not lowerName:find("decor") then
				for _, prefix in ipairs(worldData.prefixes) do
					local numStr = objName:match("^" .. escapePattern(prefix) .. "(%d+)$")
					if numStr then
						local idx = tonumber(numStr)
						if idx and not seenIndices[idx] then
							seenIndices[idx] = true
							table.insert(found, { index = idx, instance = obj })
						end
						break
					end
				end
			end
		end
	end

	table.sort(found, function(a, b)
		return a.index < b.index
	end)

	return found
end

local function getFreeMachines(machines)
	local freeList = {}
	for _, entry in ipairs(machines) do
		if not isMachineBusyByOther(entry.instance) then
			table.insert(freeList, entry)
		end
	end
	return freeList
end

local function getNearestUnvisitedRollMachine(machines, rootPosition, visitedSet)
	local bestEntry = nil
	local bestCenterCF = nil
	local shortestDist = math.huge

	for _, entry in ipairs(machines) do
		if not visitedSet[entry.index] and entry.instance and entry.instance.Parent and not isMachineBusyByOther(entry.instance) then
			local centerCF = getTargetCenter(entry.instance)
			if centerCF then
				local dist = (centerCF.Position - rootPosition).Magnitude
				if dist < shortestDist then
					shortestDist = dist
					bestEntry = entry
					bestCenterCF = centerCF
				end
			end
		end
	end

	return bestEntry, bestCenterCF, shortestDist
end

local function performSmartWalkStep(freeMachines, visitedInCycle, currentMachineEntry, expectedTaskName, currentSession, getShowPathFunc, getWalkEnabledFunc, extraAbortFunc)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		task.wait(0.2)
		return currentMachineEntry
	end

	if not freeMachines or #freeMachines == 0 then
		clearPathVisuals()
		task.wait(0.25)
		return nil
	end

	local nextEntry, nextCenterCF = getNearestUnvisitedRollMachine(freeMachines, rootPart.Position, visitedInCycle)

	if not nextEntry then
		for k in pairs(visitedInCycle) do
			visitedInCycle[k] = nil
		end
		nextEntry, nextCenterCF = getNearestUnvisitedRollMachine(freeMachines, rootPart.Position, visitedInCycle)
	end

	if not nextEntry or not nextCenterCF then
		clearPathVisuals()
		task.wait(0.2)
		return currentMachineEntry
	end

	visitedInCycle[nextEntry.index] = true

	walkAlongPath(
		nextEntry.instance,
		nextCenterCF.Position,
		expectedTaskName,
		currentSession,
		getShowPathFunc,
		function()
			if not getWalkEnabledFunc() then
				return true
			end
			if isMachineBusyByOther(nextEntry.instance) then
				return true
			end
			if extraAbortFunc and extraAbortFunc() then
				return true
			end
			return false
		end
	)

	return nextEntry
end


-- =====================================================================
-- [МОДУЛЬ 8] АВТО-ЭКИПИРОВКА, СПОСОБНОСТИ, REBIRTH И ПЕРЕХОД ПО ЭРАМ
-- =====================================================================
local function fireInventoryBestButton(buttonName)
	local now = os.clock()
	local progressSig = tostring(player:GetAttribute("BadgeRolls") or 0)
		.. "_" .. tostring(player:GetAttribute("Stage") or 1)
		.. "_" .. tostring(player:GetAttribute("BadgeCraft") or 0)

	if lastEquipProgressSig[buttonName] == progressSig and (now - (lastEquipCheckTime[buttonName] or 0)) < 10 then
		return
	end
	lastEquipProgressSig[buttonName] = progressSig
	lastEquipCheckTime[buttonName] = now

	local invRemotes = ReplicatedStorage:FindFirstChild("InventoryRemotes")
	local invAction = invRemotes and invRemotes:FindFirstChild("Action")
	if not invAction or not invAction:IsA("RemoteFunction") then return end

	local targetKind = (buttonName == "BestWeapon") and "Weapon" or "Armour"

	task.spawn(function()
		local ok, res = pcall(function()
			return invAction:InvokeServer("get")
		end)
		if not ok or type(res) ~= "table" or type(res.snapshot) ~= "table" then
			return
		end

		local items = res.snapshot.items
		local equippedMap = res.snapshot.equipped
		if type(items) ~= "table" then return end

		local rawEquipped = (type(equippedMap) == "table") and (equippedMap[targetKind] or equippedMap[targetKind:lower()]) or nil
		local currentEquippedName = nil
		local currentEquippedPower = 0

		if type(rawEquipped) == "string" then
			currentEquippedName = rawEquipped
		elseif type(rawEquipped) == "table" then
			currentEquippedName = rawEquipped.name or rawEquipped.id
			currentEquippedPower = tonumber(rawEquipped.power) or 0
		end

		if currentEquippedName and currentEquippedPower <= 0 then
			for _, item in ipairs(items) do
				if type(item) == "table" and item.kind == targetKind and item.name == currentEquippedName then
					currentEquippedPower = tonumber(item.power) or 0
					break
				end
			end
		end

		local bestItemName = nil
		local bestItemPower = -1

		for _, item in ipairs(items) do
			if type(item) == "table" and item.kind == targetKind then
				if item.eraLock == nil or item.eraLock == "" or item.eraLock == false then
					local pwr = tonumber(item.power) or 0
					if pwr > bestItemPower then
						bestItemPower = pwr
						bestItemName = item.name
					end
				end
			end
		end

		if not bestItemName then return end
		if bestItemName == currentEquippedName or bestItemName == lastEquippedCache[targetKind] then
			return
		end
		if currentEquippedPower > 0 and bestItemPower <= currentEquippedPower then
			return
		end

		lastEquippedCache[targetKind] = bestItemName
		pcall(function()
			invAction:InvokeServer("equip", targetKind, bestItemName)
		end)
	end)
end

local function triggerRebirth()
	local now = os.clock()
	local sig = tostring(player:GetAttribute("Stage") or 1) .. "_" .. tostring(player:GetAttribute("BadgeRolls") or 0)
	if sig == lastRebirthSig and (now - lastRebirthCheckTime) < 10 then
		return
	end
	lastRebirthSig = sig
	lastRebirthCheckTime = now

	local rebirthGui = playerGui:FindFirstChild("RebirthGui")
	if not rebirthGui then return end
	local root = rebirthGui:FindFirstChild("Root")
	local panel = root and root:FindFirstChild("Panel")
	local rebirthBtn = (panel and panel:FindFirstChild("RebirthButton")) or rebirthGui:FindFirstChild("RebirthButton", true)
	if not rebirthBtn or not rebirthBtn:IsA("GuiButton") then return end

	for _, lbl in ipairs(rebirthBtn:GetDescendants()) do
		if lbl:IsA("TextLabel") and lbl.Visible then
			local txt = lbl.Text:lower()
			if txt:find("reach") or txt:find("need") or txt:find("lock") or txt:find("require") then
				return
			end
		end
	end

	fireGuiButton(rebirthBtn)
end

local function triggerArmourAbilities()
	local armourAb = ReplicatedStorage:FindFirstChild("ArmourAbility")
	local eraArmourAb = ReplicatedStorage:FindFirstChild("EraArmourAbility")
	if armourAb and armourAb:IsA("RemoteEvent") then
		pcall(function() armourAb:FireServer() end)
	end
	if eraArmourAb and eraArmourAb:IsA("RemoteEvent") then
		pcall(function() eraArmourAb:FireServer() end)
	end
end

local function getHighestUnlockedEra()
	local stageAttr = tonumber(player:GetAttribute("Stage"))
	if stageAttr and stageAttr >= 1 and stageAttr <= 14 then
		return stageAttr
	end
	local eraHereAttr = tonumber(player:GetAttribute("EraHere"))
	if eraHereAttr and eraHereAttr >= 1 and eraHereAttr <= 14 then
		return eraHereAttr
	end
	return 1
end

local function teleportToEra(eraIndex)
	if os.clock() - lastEraTeleportTime < ERA_TELEPORT_COOLDOWN then
		return false
	end
	lastEraTeleportTime = os.clock()

	local eraRem = ReplicatedStorage:FindFirstChild("EraTeleport")
	if eraRem and eraRem:IsA("RemoteEvent") then
		pcall(function() eraRem:FireServer(eraIndex) end)
		pcall(function() eraRem:FireServer("Era" .. eraIndex) end)
	end

	local tpGui = playerGui:FindFirstChild("EraTeleportGui")
	if tpGui then
		local eraBtn = tpGui:FindFirstChild("Era" .. eraIndex, true)
		if eraBtn then
			fireGuiButton(eraBtn)
		end
		task.wait(0.1)
		local closeTp = tpGui:FindFirstChild("Close", true)
		if closeTp then
			fireGuiButton(closeTp)
		end
	end
	return true
end

local function getOwnedKeyTool()
	local containers = { player.Character, player.Backpack }
	for _, container in ipairs(containers) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") and item.Name:lower():find("key") then
					return item
				end
			end
		end
	end
	return nil
end

local function findNextStageGate(currentStage)
	local keyTool = getOwnedKeyTool()
	if not keyTool then
		return nil, nil, nil
	end

	local worldData = WORLDS_DATA[currentStage]
	local expectedGateName = worldData and worldData.nextGate
	local targetStageNum = currentStage + 1

	local kg = workspace:FindFirstChild("KeyGates")
	if kg then
		for _, gate in ipairs(kg:GetChildren()) do
			local tStage = tonumber(gate:GetAttribute("TargetStage"))
			if tStage == targetStageNum or (expectedGateName and gate.Name == expectedGateName) then
				return gate, gate:FindFirstChild("UnlockPrompt", true), keyTool
			end
		end
		local firstGate = kg:GetChildren()[1]
		if firstGate then
			return firstGate, firstGate:FindFirstChild("UnlockPrompt", true), keyTool
		end
	end

	if expectedGateName then
		local mapFolder = workspace:FindFirstChild("Map")
		if mapFolder then
			local gatePathModel = mapFolder:FindFirstChild("GatePath_" .. expectedGateName, true)
				or mapFolder:FindFirstChild(expectedGateName, true)
			if gatePathModel then
				return gatePathModel, gatePathModel:FindFirstChild("UnlockPrompt", true), keyTool
			end
		end
	end

	return nil, nil, keyTool
end


-- =====================================================================
-- [МОДУЛЬ 9] ГЛАВНЫЕ ЦИКЛЫ ФАРМА (WORLD FARM, MEGA FARM, TIX FARM)
-- =====================================================================
local function startWorldFarm(worldData)
	farmSessionId += 1
	local currentSession = farmSessionId
	activeTaskName = worldData.name
	isRefillingTixNow = false
	clearPathVisuals()

	task.spawn(function()
		local allMachines = getWorldRollMachines(worldData)
		local visitedInCycle = {}
		local currentMachineEntry = nil
		local tixSkipTable = {}

		while activeTaskName == worldData.name and farmSessionId == currentSession and screenGui.Parent do
			if shouldRefillTix() then
				currentMachineEntry = nil
				runContinuousTixChain(
					worldData.name,
					currentSession,
					tixSkipTable,
					function() return not shouldRefillTix() end,
					function() return worldSettings[worldData.name].showPath or tixShowPathEnabled end
				)
				continue
			end

			if #allMachines == 0 then
				allMachines = getWorldRollMachines(worldData)
				if #allMachines == 0 then
					task.wait(0.25)
					continue
				end
			end

			local freeMachines = getFreeMachines(allMachines)
			if #freeMachines == 0 then
				clearPathVisuals()
				task.wait(0.15)
				continue
			end

			local settings = worldSettings[worldData.name]

			if settings and settings.walkMode then
				currentMachineEntry = performSmartWalkStep(
					freeMachines,
					visitedInCycle,
					currentMachineEntry,
					worldData.name,
					currentSession,
					function() return settings.showPath end,
					function() return settings.walkMode end,
					function() return shouldRefillTix() end
				)
			else
				visitedInCycle = {}
				currentMachineEntry = nil
				local onlyOneFree = (#freeMachines == 1)

				for _, entry in ipairs(freeMachines) do
					if activeTaskName ~= worldData.name or farmSessionId ~= currentSession or not screenGui.Parent then
						break
					end
					if settings and settings.walkMode or shouldRefillTix() then
						break
					end

					if entry.instance and entry.instance.Parent and not isMachineBusyByOther(entry.instance) then
						clearPathVisuals()
						teleportToTarget(entry.instance, 3, onlyOneFree)
						task.wait(onlyOneFree and 0.6 or 1)
					end
				end
			end
		end

		clearPathVisuals()
	end)
end

local function startMegaAutoFarm()
	farmSessionId += 1
	local currentSession = farmSessionId
	activeTaskName = "MegaAutoFarm"
	isRefillingTixNow = false
	clearPathVisuals()

	task.spawn(function()
		local visitedInCycle = {}
		local currentMachineEntry = nil
		local tixSkipTable = {}

		while activeTaskName == "MegaAutoFarm" and farmSessionId == currentSession and screenGui.Parent do
			local currentStage = getHighestUnlockedEra()
			local eraHere = tonumber(player:GetAttribute("EraHere")) or currentStage

			local ownedKey = getOwnedKeyTool()
			if ownedKey then
				clearPathVisuals()
				currentMachineEntry = nil

				if eraHere < currentStage then
					teleportToEra(currentStage)
					task.wait(1.0)
					currentStage = getHighestUnlockedEra()
				end

				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid and ownedKey.Parent == player.Backpack then
					humanoid:EquipTool(ownedKey)
					task.wait(0.15)
				end

				local gate, unlockPrompt = findNextStageGate(currentStage)
				if gate then
					local anchor = gate:FindFirstChild("PromptAnchor", true) or gate
					local anchorCF = getTargetCenter(anchor)

					if anchorCF then
						if megaWalkMode then
							walkAlongPath(anchor, anchorCF.Position, "MegaAutoFarm", currentSession, function() return megaShowPath end, nil)
						else
							teleportToTarget(anchor, 2, false)
						end

						task.wait(0.4)
						local kgGate, kgPrompt = findNextStageGate(currentStage)
						local activePrompt = kgPrompt or unlockPrompt
						if activePrompt and fireproximityprompt then
							pcall(function() fireproximityprompt(activePrompt) end)
						end

						local activeGate = kgGate or gate
						local portal = activeGate:FindFirstChild("Portal", true) or activeGate
						local waitStart = os.clock()

						while activeTaskName == "MegaAutoFarm"
							and farmSessionId == currentSession
							and screenGui.Parent
							and getHighestUnlockedEra() == currentStage
							and (os.clock() - waitStart) < 6.0
						do
							teleportToTarget(portal, 2, true)
							if activePrompt and fireproximityprompt then
								pcall(function() fireproximityprompt(activePrompt) end)
							end
							task.wait(0.4)
						end

						if getHighestUnlockedEra() > currentStage then
							visitedInCycle = {}
						end
					end
				end

				task.wait(0.2)
				continue
			end

			if shouldRefillTix() then
				currentMachineEntry = nil
				runContinuousTixChain(
					"MegaAutoFarm",
					currentSession,
					tixSkipTable,
					function() return (not shouldRefillTix()) or (getOwnedKeyTool() ~= nil) end,
					function() return megaShowPath or tixShowPathEnabled end
				)
				continue
			end

			if eraHere < currentStage then
				teleportToEra(currentStage)
				task.wait(1.0)
				currentStage = getHighestUnlockedEra()
			end

			local worldData = WORLDS_DATA[currentStage] or WORLDS_DATA[1]
			local allMachines = getWorldRollMachines(worldData)

			if #allMachines == 0 then
				teleportToEra(currentStage)
				task.wait(1.0)
				allMachines = getWorldRollMachines(worldData)
				if #allMachines == 0 then
					task.wait(0.25)
					continue
				end
			end

			local freeMachines = getFreeMachines(allMachines)
			if #freeMachines == 0 then
				clearPathVisuals()
				task.wait(0.15)
				continue
			end

			if megaWalkMode then
				currentMachineEntry = performSmartWalkStep(
					freeMachines,
					visitedInCycle,
					currentMachineEntry,
					"MegaAutoFarm",
					currentSession,
					function() return megaShowPath end,
					function() return megaWalkMode end,
					function() return (getOwnedKeyTool() ~= nil) or shouldRefillTix() end
				)
			else
				visitedInCycle = {}
				currentMachineEntry = nil
				local onlyOneFree = (#freeMachines == 1)

				for _, entry in ipairs(freeMachines) do
					if activeTaskName ~= "MegaAutoFarm" or farmSessionId ~= currentSession or not screenGui.Parent then
						break
					end
					if getOwnedKeyTool() ~= nil or megaWalkMode or shouldRefillTix() then
						break
					end

					if entry.instance and entry.instance.Parent and not isMachineBusyByOther(entry.instance) then
						clearPathVisuals()
						teleportToTarget(entry.instance, 3, onlyOneFree)
						task.wait(onlyOneFree and 0.6 or 1)
					end
				end
			end
		end

		clearPathVisuals()
	end)
end

local function startTixFarm()
	farmSessionId += 1
	local currentSession = farmSessionId
	activeTaskName = "AutoCollectTix"

	task.spawn(function()
		local skipTable = {}
		runContinuousTixChain(
			"AutoCollectTix",
			currentSession,
			skipTable,
			nil,
			function() return tixShowPathEnabled end
		)
	end)
end

task.spawn(function()
	while screenGui and screenGui.Parent do
		if autoBestWeaponEnabled then
			fireInventoryBestButton("BestWeapon")
		end
		if autoBestArmourEnabled then
			fireInventoryBestButton("BestArmour")
		end
		if autoArmourAbilityEnabled then
			triggerArmourAbilities()
		end
		if autoRebirthEnabled then
			triggerRebirth()
		end
		task.wait(2.5)
	end
end)


-- =====================================================================
-- [МОДУЛЬ 10] ИНТЕРФЕЙС (GUI, ВКЛАДКИ, ТУМБЛЕРЫ, ПЕРЕТАСКИВАНИЕ)
-- =====================================================================
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 440, 0, 275)
mainFrame.Position = UDim2.new(0.5, -220, 0.5, -137)
mainFrame.BackgroundColor3 = THEME.BgMain
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(255, 255, 255)
mainStroke.Thickness = 1.5
mainStroke.Parent = mainFrame

local strokeGradient = Instance.new("UIGradient")
strokeGradient.Color = ACCENT_GRADIENT
strokeGradient.Rotation = 45
strokeGradient.Parent = mainStroke

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundColor3 = THEME.HeaderBg
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 10)
topCorner.Parent = topBar

local topBarPatch = Instance.new("Frame")
topBarPatch.Size = UDim2.new(1, 0, 0, 10)
topBarPatch.Position = UDim2.new(0, 0, 1, -10)
topBarPatch.BackgroundColor3 = THEME.HeaderBg
topBarPatch.BorderSizePixel = 0
topBarPatch.Parent = topBar

local headerLine = Instance.new("Frame")
headerLine.Size = UDim2.new(1, -16, 0, 2)
headerLine.Position = UDim2.new(0, 8, 1, -2)
headerLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
headerLine.BorderSizePixel = 0
headerLine.ZIndex = 2
headerLine.Parent = topBar

local headerLineGrad = Instance.new("UIGradient")
headerLineGrad.Color = ACCENT_GRADIENT
headerLineGrad.Parent = headerLine

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 8, 0, 8)
statusDot.Position = UDim2.new(0, 14, 0.5, -4)
statusDot.BackgroundColor3 = THEME.AccentCyan
statusDot.BorderSizePixel = 0
statusDot.ZIndex = 2
statusDot.Parent = topBar

local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = statusDot

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0, 130, 1, 0)
titleLabel.Position = UDim2.new(0, 28, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "NEXUS // HUB"
titleLabel.TextColor3 = THEME.TextMain
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 2
titleLabel.Parent = topBar

local keyBadge = Instance.new("Frame")
keyBadge.Size = UDim2.new(0, 52, 0, 20)
keyBadge.Position = UDim2.new(0, 148, 0.5, -10)
keyBadge.BackgroundColor3 = THEME.BadgeBg
keyBadge.BorderSizePixel = 0
keyBadge.ZIndex = 2
keyBadge.Parent = topBar

local keyCorner = Instance.new("UICorner")
keyCorner.CornerRadius = UDim.new(0, 5)
keyCorner.Parent = keyBadge

local keyStroke = Instance.new("UIStroke")
keyStroke.Color = THEME.StrokeDefault
keyStroke.Thickness = 1
keyStroke.Parent = keyBadge

local keyLabel = Instance.new("TextLabel")
keyLabel.Size = UDim2.new(1, 0, 1, 0)
keyLabel.BackgroundTransparency = 1
keyLabel.Text = "RShift"
keyLabel.TextColor3 = THEME.AccentCyan
keyLabel.Font = Enum.Font.GothamBold
keyLabel.TextSize = 11
keyLabel.ZIndex = 2
keyLabel.Parent = keyBadge

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Name = "MinimizeBtn"
minimizeBtn.Size = UDim2.new(0, 26, 0, 26)
minimizeBtn.Position = UDim2.new(1, -64, 0.5, -13)
minimizeBtn.BackgroundColor3 = THEME.BadgeBg
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = THEME.TextMain
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 16
minimizeBtn.AutoButtonColor = false
minimizeBtn.ZIndex = 2
minimizeBtn.Parent = topBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minimizeBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -32, 0.5, -13)
closeBtn.BackgroundColor3 = THEME.BadgeBg
closeBtn.Text = "X"
closeBtn.TextColor3 = THEME.TextMain
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 2
closeBtn.Parent = topBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

minimizeBtn.MouseEnter:Connect(function()
	TweenService:Create(minimizeBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.StrokeDefault }):Play()
end)
minimizeBtn.MouseLeave:Connect(function()
	TweenService:Create(minimizeBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.BadgeBg }):Play()
end)

closeBtn.MouseEnter:Connect(function()
	TweenService:Create(closeBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.Danger }):Play()
end)
closeBtn.MouseLeave:Connect(function()
	TweenService:Create(closeBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.BadgeBg }):Play()
end)

local toggleKeyConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.RightShift and screenGui and screenGui.Parent then
		mainFrame.Visible = not mainFrame.Visible
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	activeTaskName = nil
	autoBestWeaponEnabled = false
	autoBestArmourEnabled = false
	autoArmourAbilityEnabled = false
	autoRebirthEnabled = false
	autoTixRefillEnabled = false
	antiAfkEnabled = false
	antiKnockbackEnabled = false
	noclipEnabled = false
	farmSessionId += 1
	restoreDefaultWalkSpeed()
	restoreCharacterCollide()
	if toggleKeyConnection then
		toggleKeyConnection:Disconnect()
	end
	if antiAfkConnection then
		antiAfkConnection:Disconnect()
	end
	if antiKbConnection then
		antiKbConnection:Disconnect()
	end
	if noclipConnection then
		noclipConnection:Disconnect()
	end
	clearPathVisuals()
	pathFolder:Destroy()
	screenGui:Destroy()
end)

local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
sidebar.Size = UDim2.new(0, 128, 1, -52)
sidebar.Position = UDim2.new(0, 8, 0, 44)
sidebar.BackgroundColor3 = THEME.PanelBg
sidebar.BorderSizePixel = 0
sidebar.Parent = mainFrame

local sideCorner = Instance.new("UICorner")
sideCorner.CornerRadius = UDim.new(0, 8)
sideCorner.Parent = sidebar

local sideStroke = Instance.new("UIStroke")
sideStroke.Color = THEME.StrokeDefault
sideStroke.Thickness = 1
sideStroke.Parent = sidebar

local sideLayout = Instance.new("UIListLayout")
sideLayout.Padding = UDim.new(0, 6)
sideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Parent = sidebar

local sidePadding = Instance.new("UIPadding")
sidePadding.PaddingTop = UDim.new(0, 8)
sidePadding.Parent = sidebar

local contentArea = Instance.new("Frame")
contentArea.Name = "ContentArea"
contentArea.Size = UDim2.new(1, -152, 1, -52)
contentArea.Position = UDim2.new(0, 144, 0, 44)
contentArea.BackgroundColor3 = THEME.PanelBg
contentArea.BorderSizePixel = 0
contentArea.Parent = mainFrame

local contentCorner = Instance.new("UICorner")
contentCorner.CornerRadius = UDim.new(0, 8)
contentCorner.Parent = contentArea

local contentStroke = Instance.new("UIStroke")
contentStroke.Color = THEME.StrokeDefault
contentStroke.Thickness = 1
contentStroke.Parent = contentArea

local function createPage(name, isVisible)
	local page = Instance.new("ScrollingFrame")
	page.Name = name
	page.Size = UDim2.new(1, -14, 1, -14)
	page.Position = UDim2.new(0, 7, 0, 7)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 3
	page.ScrollBarImageColor3 = THEME.AccentCyan
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.BorderSizePixel = 0
	page.Visible = isVisible
	page.Parent = contentArea

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 2)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 2)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = page

	return page
end

local worldsPage = createPage("WorldsPage", true)
local tixPage = createPage("TixPage", false)
local equipPage = createPage("EquipPage", false)
local autoPage = createPage("AutoPage", false)
local miscPage = createPage("MiscPage", false)

local tabItems = {}
local tabPages = {}

local function switchTab(tabKey)
	for key, item in pairs(tabItems) do
		local isSelected = (key == tabKey)
		TweenService:Create(item.btn, TweenInfo.new(0.18), {
			BackgroundColor3 = isSelected and THEME.BadgeBg or THEME.CardBg
		}):Play()
		item.label.TextColor3 = isSelected and THEME.TextMain or THEME.TextMuted
		item.indicator.Visible = isSelected
		item.stroke.Color = isSelected and THEME.AccentCyan or THEME.StrokeDefault
		tabPages[key].Visible = isSelected
	end
end

local function createTabButton(key, text, iconStr, order, isDefault)
	local btn = Instance.new("TextButton")
	btn.Name = key .. "TabBtn"
	btn.LayoutOrder = order
	btn.Size = UDim2.new(1, -14, 0, 34)
	btn.BackgroundColor3 = isDefault and THEME.BadgeBg or THEME.CardBg
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = sidebar

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = isDefault and THEME.AccentCyan or THEME.StrokeDefault
	stroke.Thickness = 1
	stroke.Parent = btn

	local indicator = Instance.new("Frame")
	indicator.Size = UDim2.new(0, 3, 0, 18)
	indicator.Position = UDim2.new(0, 4, 0.5, -9)
	indicator.BackgroundColor3 = THEME.AccentCyan
	indicator.BorderSizePixel = 0
	indicator.Visible = isDefault
	indicator.Parent = btn

	local indCorner = Instance.new("UICorner")
	indCorner.CornerRadius = UDim.new(1, 0)
	indCorner.Parent = indicator

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Size = UDim2.new(0, 20, 0, 20)
	iconLbl.Position = UDim2.new(0, 11, 0.5, -10)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Text = iconStr
	iconLbl.TextSize = 13
	iconLbl.Font = Enum.Font.GothamBold
	iconLbl.TextColor3 = THEME.TextMain
	iconLbl.Parent = btn

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -38, 1, 0)
	lbl.Position = UDim2.new(0, 35, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = isDefault and THEME.TextMain or THEME.TextMuted
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = btn

	btn.MouseButton1Click:Connect(function()
		switchTab(key)
	end)

	tabItems[key] = {
		btn = btn,
		label = lbl,
		indicator = indicator,
		stroke = stroke
	}
end

createTabButton("Worlds", "Worlds", "🌍", 1, true)
createTabButton("Tix", "Tix Farm", "🪙", 2, false)
createTabButton("Equip", "Equipment", "⚔️", 3, false)
createTabButton("Auto", "Auto", "⚙️", 4, false)
createTabButton("Misc", "Misc", "🧩", 5, false)

tabPages["Worlds"] = worldsPage
tabPages["Tix"] = tixPage
tabPages["Equip"] = equipPage
tabPages["Auto"] = autoPage
tabPages["Misc"] = miscPage

local switchTweenInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function createSwitchElement(parentFrame, posXOffset, initialState)
	local state = initialState == true
	local switchTrack = Instance.new("TextButton")
	switchTrack.Name = "SwitchTrack"
	switchTrack.Size = UDim2.new(0, 42, 0, 22)
	switchTrack.Position = UDim2.new(1, posXOffset, 0.5, -11)
	switchTrack.BackgroundColor3 = state and THEME.SwitchOn or THEME.SwitchOff
	switchTrack.BorderSizePixel = 0
	switchTrack.Text = ""
	switchTrack.AutoButtonColor = false
	switchTrack.Parent = parentFrame

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = switchTrack

	local switchKnob = Instance.new("Frame")
	switchKnob.Name = "Knob"
	switchKnob.Size = UDim2.new(0, 16, 0, 16)
	switchKnob.Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
	switchKnob.BackgroundColor3 = THEME.TextMain
	switchKnob.BorderSizePixel = 0
	switchKnob.Parent = switchTrack

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = switchKnob

	local function setVisual(newState)
		if newState then
			TweenService:Create(switchTrack, switchTweenInfo, { BackgroundColor3 = THEME.SwitchOn }):Play()
			TweenService:Create(switchKnob, switchTweenInfo, { Position = UDim2.new(1, -19, 0.5, -8) }):Play()
		else
			TweenService:Create(switchTrack, switchTweenInfo, { BackgroundColor3 = THEME.SwitchOff }):Play()
			TweenService:Create(switchKnob, switchTweenInfo, { Position = UDim2.new(0, 3, 0.5, -8) }):Play()
		end
	end

	return switchTrack, setVisual
end

local function attachCardHover(cardFrame, cardStroke)
	cardFrame.MouseEnter:Connect(function()
		TweenService:Create(cardStroke, TweenInfo.new(0.15), { Color = THEME.AccentCyan }):Play()
	end)
	cardFrame.MouseLeave:Connect(function()
		TweenService:Create(cardStroke, TweenInfo.new(0.15), { Color = THEME.StrokeDefault }):Play()
	end)
end

local function createSubOptionRow(parentContainer, yPos, iconStr, labelText, initialState, onToggle)
	local subRow = Instance.new("Frame")
	subRow.Size = UDim2.new(1, 0, 0, 36)
	subRow.Position = UDim2.new(0, 0, 0, yPos)
	subRow.BackgroundColor3 = THEME.SubCardBg
	subRow.BorderSizePixel = 0
	subRow.Parent = parentContainer

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Size = UDim2.new(0, 20, 0, 20)
	iconLbl.Position = UDim2.new(0, 12, 0.5, -10)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Text = iconStr
	iconLbl.TextSize = 13
	iconLbl.Font = Enum.Font.GothamBold
	iconLbl.TextColor3 = THEME.TextMain
	iconLbl.Parent = subRow

	local subLabel = Instance.new("TextLabel")
	subLabel.Size = UDim2.new(1, -96, 1, 0)
	subLabel.Position = UDim2.new(0, 38, 0, 0)
	subLabel.BackgroundTransparency = 1
	subLabel.Text = labelText
	subLabel.TextColor3 = THEME.TextMuted
	subLabel.Font = Enum.Font.GothamMedium
	subLabel.TextSize = 12
	subLabel.TextXAlignment = Enum.TextXAlignment.Left
	subLabel.Parent = subRow

	local sw, setSw = createSwitchElement(subRow, -50, initialState)
	sw.MouseButton1Click:Connect(function()
		onToggle(setSw)
	end)
end

local function createSubInputRow(parentContainer, yPos, iconStr, labelText, defaultVal, onNumberChanged)
	local subRow = Instance.new("Frame")
	subRow.Size = UDim2.new(1, 0, 0, 36)
	subRow.Position = UDim2.new(0, 0, 0, yPos)
	subRow.BackgroundColor3 = THEME.SubCardBg
	subRow.BorderSizePixel = 0
	subRow.Parent = parentContainer

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Size = UDim2.new(0, 20, 0, 20)
	iconLbl.Position = UDim2.new(0, 12, 0.5, -10)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Text = iconStr
	iconLbl.TextSize = 13
	iconLbl.Font = Enum.Font.GothamBold
	iconLbl.TextColor3 = THEME.TextMain
	iconLbl.Parent = subRow

	local subLabel = Instance.new("TextLabel")
	subLabel.Size = UDim2.new(1, -115, 1, 0)
	subLabel.Position = UDim2.new(0, 38, 0, 0)
	subLabel.BackgroundTransparency = 1
	subLabel.Text = labelText
	subLabel.TextColor3 = THEME.TextMuted
	subLabel.Font = Enum.Font.GothamMedium
	subLabel.TextSize = 12
	subLabel.TextXAlignment = Enum.TextXAlignment.Left
	subLabel.Parent = subRow

	local inputBox = Instance.new("TextBox")
	inputBox.Size = UDim2.new(0, 56, 0, 22)
	inputBox.Position = UDim2.new(1, -64, 0.5, -11)
	inputBox.BackgroundColor3 = THEME.BadgeBg
	inputBox.BorderSizePixel = 0
	inputBox.Text = tostring(defaultVal)
	inputBox.PlaceholderText = tostring(defaultVal)
	inputBox.TextColor3 = THEME.AccentCyan
	inputBox.PlaceholderColor3 = THEME.TextMuted
	inputBox.Font = Enum.Font.GothamBold
	inputBox.TextSize = 12
	inputBox.ClearTextOnFocus = false
	inputBox.Parent = subRow

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 5)
	boxCorner.Parent = inputBox

	local boxStroke = Instance.new("UIStroke")
	boxStroke.Color = THEME.StrokeDefault
	boxStroke.Thickness = 1
	boxStroke.Parent = inputBox

	local lastValid = defaultVal
	inputBox.FocusLost:Connect(function()
		local num = tonumber(inputBox.Text)
		if num and num >= 1 then
			lastValid = math.floor(num)
			inputBox.Text = tostring(lastValid)
			onNumberChanged(lastValid)
		else
			inputBox.Text = tostring(lastValid)
		end
	end)
end

local function createSimpleToggleRow(parentPage, taskKey, displayName, iconText, orderIndex, isExclusive, initialState, onToggleCallback)
	local row = Instance.new("Frame")
	row.Name = string.format("%02d_%s", orderIndex, taskKey)
	row.LayoutOrder = orderIndex
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = THEME.CardBg
	row.BorderSizePixel = 0
	row.Parent = parentPage

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 7)
	rowCorner.Parent = row

	local rowStroke = Instance.new("UIStroke")
	rowStroke.Color = THEME.StrokeDefault
	rowStroke.Thickness = 1
	rowStroke.Parent = row

	attachCardHover(row, rowStroke)

	local iconBadge = Instance.new("Frame")
	iconBadge.Size = UDim2.new(0, 26, 0, 26)
	iconBadge.Position = UDim2.new(0, 7, 0.5, -13)
	iconBadge.BackgroundColor3 = THEME.BadgeBg
	iconBadge.BorderSizePixel = 0
	iconBadge.Parent = row

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 6)
	iconCorner.Parent = iconBadge

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = iconText
	iconLabel.TextSize = 14
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextColor3 = THEME.TextMain
	iconLabel.Parent = iconBadge

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -100, 1, 0)
	nameLabel.Position = UDim2.new(0, 41, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = displayName
	nameLabel.TextColor3 = THEME.TextMain
	nameLabel.Font = Enum.Font.GothamSemibold
	nameLabel.TextSize = 13
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = row

	local isEnabled = initialState == true
	local switchTrack, setVisual = createSwitchElement(row, -50, isEnabled)

	local function setVisualState(state)
		isEnabled = state
		setVisual(state)
	end

	if isExclusive then
		exclusiveToggleSetters[taskKey] = setVisualState
	end

	switchTrack.MouseButton1Click:Connect(function()
		local nextState = not isEnabled
		if isExclusive then
			for otherKey, setter in pairs(exclusiveToggleSetters) do
				if otherKey ~= taskKey then
					setter(false)
				end
			end
		end
		setVisualState(nextState)
		onToggleCallback(nextState)
	end)
end

local function createDualOptionExpandableRow(parentPage, taskKey, displayName, iconText, orderIndex, initWalk, initPath, onMainToggle, onWalkToggle, onPathToggle)
	local container = Instance.new("Frame")
	container.Name = string.format("%02d_%s", orderIndex, taskKey)
	container.LayoutOrder = orderIndex
	container.Size = UDim2.new(1, 0, 0, 38)
	container.BackgroundColor3 = THEME.CardBg
	container.BorderSizePixel = 0
	container.ClipsDescendants = true
	container.Parent = parentPage

	local containerCorner = Instance.new("UICorner")
	containerCorner.CornerRadius = UDim.new(0, 7)
	containerCorner.Parent = container

	local containerStroke = Instance.new("UIStroke")
	containerStroke.Color = THEME.StrokeDefault
	containerStroke.Thickness = 1
	containerStroke.Parent = container

	attachCardHover(container, containerStroke)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 38)
	header.BackgroundTransparency = 1
	header.Parent = container

	local iconBadge = Instance.new("Frame")
	iconBadge.Size = UDim2.new(0, 26, 0, 26)
	iconBadge.Position = UDim2.new(0, 7, 0.5, -13)
	iconBadge.BackgroundColor3 = THEME.BadgeBg
	iconBadge.BorderSizePixel = 0
	iconBadge.Parent = header

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 6)
	iconCorner.Parent = iconBadge

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = iconText
	iconLabel.TextSize = 14
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextColor3 = THEME.TextMain
	iconLabel.Parent = iconBadge

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -130, 1, 0)
	nameLabel.Position = UDim2.new(0, 41, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = displayName
	nameLabel.TextColor3 = THEME.TextMain
	nameLabel.Font = Enum.Font.GothamSemibold
	nameLabel.TextSize = 13
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = header

	local arrowBtn = Instance.new("TextButton")
	arrowBtn.Name = "ExpandArrowBtn"
	arrowBtn.Size = UDim2.new(0, 24, 0, 22)
	arrowBtn.Position = UDim2.new(1, -80, 0.5, -11)
	arrowBtn.BackgroundColor3 = THEME.BadgeBg
	arrowBtn.BorderSizePixel = 0
	arrowBtn.Text = "v"
	arrowBtn.TextColor3 = THEME.AccentCyan
	arrowBtn.Font = Enum.Font.GothamBold
	arrowBtn.TextSize = 12
	arrowBtn.AutoButtonColor = false
	arrowBtn.Parent = header

	local arrowCorner = Instance.new("UICorner")
	arrowCorner.CornerRadius = UDim.new(0, 5)
	arrowCorner.Parent = arrowBtn

	arrowBtn.MouseEnter:Connect(function()
		TweenService:Create(arrowBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.StrokeDefault }):Play()
	end)
	arrowBtn.MouseLeave:Connect(function()
		TweenService:Create(arrowBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.BadgeBg }):Play()
	end)

	local mainSwitch, setMainVisual = createSwitchElement(header, -50, false)
	local isMainEnabled = false

	local function setMainState(state)
		isMainEnabled = state
		setMainVisual(state)
	end

	exclusiveToggleSetters[taskKey] = setMainState

	mainSwitch.MouseButton1Click:Connect(function()
		local nextState = not isMainEnabled
		for otherKey, setter in pairs(exclusiveToggleSetters) do
			if otherKey ~= taskKey then
				setter(false)
			end
		end
		setMainState(nextState)
		onMainToggle(nextState)
	end)

	local divider1 = Instance.new("Frame")
	divider1.Size = UDim2.new(1, -16, 0, 1)
	divider1.Position = UDim2.new(0, 8, 0, 38)
	divider1.BackgroundColor3 = THEME.StrokeDefault
	divider1.BorderSizePixel = 0
	divider1.Parent = container

	createSubOptionRow(container, 39, "🚶", "Walk Mode", initWalk, onWalkToggle)

	local divider2 = Instance.new("Frame")
	divider2.Size = UDim2.new(1, -24, 0, 1)
	divider2.Position = UDim2.new(0, 12, 0, 75)
	divider2.BackgroundColor3 = THEME.StrokeDefault
	divider2.BorderSizePixel = 0
	divider2.Parent = container

	createSubOptionRow(container, 76, "👁️", "Show Path", initPath, onPathToggle)

	local isExpanded = false
	local expandTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	arrowBtn.MouseButton1Click:Connect(function()
		isExpanded = not isExpanded
		arrowBtn.Text = isExpanded and "^" or "v"
		local targetHeight = isExpanded and 112 or 38
		TweenService:Create(container, expandTweenInfo, { Size = UDim2.new(1, 0, 0, targetHeight) }):Play()
	end)
end

local function createExpandableTixRefillRow(parentPage, orderIndex)
	local container = Instance.new("Frame")
	container.Name = string.format("%02d_AutoTixRefill", orderIndex)
	container.LayoutOrder = orderIndex
	container.Size = UDim2.new(1, 0, 0, 38)
	container.BackgroundColor3 = THEME.CardBg
	container.BorderSizePixel = 0
	container.ClipsDescendants = true
	container.Parent = parentPage

	local containerCorner = Instance.new("UICorner")
	containerCorner.CornerRadius = UDim.new(0, 7)
	containerCorner.Parent = container

	local containerStroke = Instance.new("UIStroke")
	containerStroke.Color = THEME.StrokeDefault
	containerStroke.Thickness = 1
	containerStroke.Parent = container

	attachCardHover(container, containerStroke)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 38)
	header.BackgroundTransparency = 1
	header.Parent = container

	local iconBadge = Instance.new("Frame")
	iconBadge.Size = UDim2.new(0, 26, 0, 26)
	iconBadge.Position = UDim2.new(0, 7, 0.5, -13)
	iconBadge.BackgroundColor3 = THEME.BadgeBg
	iconBadge.BorderSizePixel = 0
	iconBadge.Parent = header

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 6)
	iconCorner.Parent = iconBadge

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = "🎫"
	iconLabel.TextSize = 14
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextColor3 = THEME.TextMain
	iconLabel.Parent = iconBadge

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -130, 1, 0)
	nameLabel.Position = UDim2.new(0, 41, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "Auto Tix Refill"
	nameLabel.TextColor3 = THEME.TextMain
	nameLabel.Font = Enum.Font.GothamSemibold
	nameLabel.TextSize = 13
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = header

	local arrowBtn = Instance.new("TextButton")
	arrowBtn.Name = "ExpandArrowBtn"
	arrowBtn.Size = UDim2.new(0, 24, 0, 22)
	arrowBtn.Position = UDim2.new(1, -80, 0.5, -11)
	arrowBtn.BackgroundColor3 = THEME.BadgeBg
	arrowBtn.BorderSizePixel = 0
	arrowBtn.Text = "v"
	arrowBtn.TextColor3 = THEME.AccentCyan
	arrowBtn.Font = Enum.Font.GothamBold
	arrowBtn.TextSize = 12
	arrowBtn.AutoButtonColor = false
	arrowBtn.Parent = header

	local arrowCorner = Instance.new("UICorner")
	arrowCorner.CornerRadius = UDim.new(0, 5)
	arrowCorner.Parent = arrowBtn

	arrowBtn.MouseEnter:Connect(function()
		TweenService:Create(arrowBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.StrokeDefault }):Play()
	end)
	arrowBtn.MouseLeave:Connect(function()
		TweenService:Create(arrowBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.BadgeBg }):Play()
	end)

	local isMainEnabled = false
	local mainSwitch, setMainVisual = createSwitchElement(header, -50, false)

	mainSwitch.MouseButton1Click:Connect(function()
		isMainEnabled = not isMainEnabled
		autoTixRefillEnabled = isMainEnabled
		if not isMainEnabled then
			isRefillingTixNow = false
		end
		setMainVisual(isMainEnabled)
	end)

	local divider1 = Instance.new("Frame")
	divider1.Size = UDim2.new(1, -16, 0, 1)
	divider1.Position = UDim2.new(0, 8, 0, 38)
	divider1.BackgroundColor3 = THEME.StrokeDefault
	divider1.BorderSizePixel = 0
	divider1.Parent = container

	createSubInputRow(container, 39, "📉", "Min Tix (на спин)", minTixThreshold, function(val)
		minTixThreshold = val
	end)

	local divider2 = Instance.new("Frame")
	divider2.Size = UDim2.new(1, -24, 0, 1)
	divider2.Position = UDim2.new(0, 12, 0, 75)
	divider2.BackgroundColor3 = THEME.StrokeDefault
	divider2.BorderSizePixel = 0
	divider2.Parent = container

	createSubInputRow(container, 76, "🎯", "Target Tix (цель)", targetTixAmount, function(val)
		targetTixAmount = val
	end)

	local isExpanded = false
	local expandTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	arrowBtn.MouseButton1Click:Connect(function()
		isExpanded = not isExpanded
		arrowBtn.Text = isExpanded and "^" or "v"
		local targetHeight = isExpanded and 112 or 38
		TweenService:Create(container, expandTweenInfo, { Size = UDim2.new(1, 0, 0, targetHeight) }):Play()
	end)
end

local function createExpandableTixRow(parentPage, orderIndex)
	local container = Instance.new("Frame")
	container.Name = string.format("%02d_AutoCollectTixContainer", orderIndex)
	container.LayoutOrder = orderIndex
	container.Size = UDim2.new(1, 0, 0, 38)
	container.BackgroundColor3 = THEME.CardBg
	container.BorderSizePixel = 0
	container.ClipsDescendants = true
	container.Parent = parentPage

	local containerCorner = Instance.new("UICorner")
	containerCorner.CornerRadius = UDim.new(0, 7)
	containerCorner.Parent = container

	local containerStroke = Instance.new("UIStroke")
	containerStroke.Color = THEME.StrokeDefault
	containerStroke.Thickness = 1
	containerStroke.Parent = container

	attachCardHover(container, containerStroke)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 38)
	header.BackgroundTransparency = 1
	header.Parent = container

	local iconBadge = Instance.new("Frame")
	iconBadge.Size = UDim2.new(0, 26, 0, 26)
	iconBadge.Position = UDim2.new(0, 7, 0.5, -13)
	iconBadge.BackgroundColor3 = THEME.BadgeBg
	iconBadge.BorderSizePixel = 0
	iconBadge.Parent = header

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 6)
	iconCorner.Parent = iconBadge

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = "🪙"
	iconLabel.TextSize = 14
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextColor3 = THEME.TextMain
	iconLabel.Parent = iconBadge

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -130, 1, 0)
	nameLabel.Position = UDim2.new(0, 41, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "Auto Collect Tix"
	nameLabel.TextColor3 = THEME.TextMain
	nameLabel.Font = Enum.Font.GothamSemibold
	nameLabel.TextSize = 13
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = header

	local arrowBtn = Instance.new("TextButton")
	arrowBtn.Name = "ExpandArrowBtn"
	arrowBtn.Size = UDim2.new(0, 24, 0, 22)
	arrowBtn.Position = UDim2.new(1, -80, 0.5, -11)
	arrowBtn.BackgroundColor3 = THEME.BadgeBg
	arrowBtn.BorderSizePixel = 0
	arrowBtn.Text = "v"
	arrowBtn.TextColor3 = THEME.AccentCyan
	arrowBtn.Font = Enum.Font.GothamBold
	arrowBtn.TextSize = 12
	arrowBtn.AutoButtonColor = false
	arrowBtn.Parent = header

	local arrowCorner = Instance.new("UICorner")
	arrowCorner.CornerRadius = UDim.new(0, 5)
	arrowCorner.Parent = arrowBtn

	arrowBtn.MouseEnter:Connect(function()
		TweenService:Create(arrowBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.StrokeDefault }):Play()
	end)
	arrowBtn.MouseLeave:Connect(function()
		TweenService:Create(arrowBtn, TweenInfo.new(0.15), { BackgroundColor3 = THEME.BadgeBg }):Play()
	end)

	local mainSwitch, setMainVisual = createSwitchElement(header, -50, false)
	local isMainEnabled = false

	local function setMainState(state)
		isMainEnabled = state
		setMainVisual(state)
	end

	exclusiveToggleSetters["AutoCollectTix"] = setMainState

	mainSwitch.MouseButton1Click:Connect(function()
		local nextState = not isMainEnabled
		for otherKey, setter in pairs(exclusiveToggleSetters) do
			if otherKey ~= "AutoCollectTix" then
				setter(false)
			end
		end
		setMainState(nextState)
		if nextState then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			captureBaseWalkSpeed(hum)
			startTixFarm()
		else
			if activeTaskName == "AutoCollectTix" then
				activeTaskName = nil
				farmSessionId += 1
				clearPathVisuals()
			end
			restoreDefaultWalkSpeed()
		end
	end)

	local divider1 = Instance.new("Frame")
	divider1.Size = UDim2.new(1, -16, 0, 1)
	divider1.Position = UDim2.new(0, 8, 0, 38)
	divider1.BackgroundColor3 = THEME.StrokeDefault
	divider1.BorderSizePixel = 0
	divider1.Parent = container

	createSubOptionRow(container, 39, "👁️", "Show Path", tixShowPathEnabled, function(setSw)
		tixShowPathEnabled = not tixShowPathEnabled
		setSw(tixShowPathEnabled)
		if not tixShowPathEnabled and activeTaskName == "AutoCollectTix" then
			clearPathVisuals()
		end
	end)

	local divider2 = Instance.new("Frame")
	divider2.Size = UDim2.new(1, -24, 0, 1)
	divider2.Position = UDim2.new(0, 12, 0, 75)
	divider2.BackgroundColor3 = THEME.StrokeDefault
	divider2.BorderSizePixel = 0
	divider2.Parent = container

	-- Строка скорости: [Стандарт] + [Ползунок + Rec: 50–70] + [Кликабельное значение / ручной ввод]
	local speedRow = Instance.new("Frame")
	speedRow.Size = UDim2.new(1, 0, 0, 46)
	speedRow.Position = UDim2.new(0, 0, 0, 76)
	speedRow.BackgroundColor3 = THEME.SubCardBg
	speedRow.BorderSizePixel = 0
	speedRow.Parent = container

	local recHintLabel = Instance.new("TextLabel")
	recHintLabel.Name = "RecSpeedHint"
	recHintLabel.Size = UDim2.new(1, -152, 0, 12)
	recHintLabel.Position = UDim2.new(0, 76, 1, -14)
	recHintLabel.BackgroundTransparency = 1
	recHintLabel.Text = "Rec: 50–70"
	recHintLabel.TextColor3 = THEME.TextMuted
	recHintLabel.Font = Enum.Font.GothamMedium
	recHintLabel.TextSize = 9
	recHintLabel.TextXAlignment = Enum.TextXAlignment.Center
	recHintLabel.Parent = speedRow

	local stdBtn = Instance.new("TextButton")
	stdBtn.Size = UDim2.new(0, 62, 0, 22)
	stdBtn.Position = UDim2.new(0, 8, 0.5, -11)
	stdBtn.BackgroundColor3 = THEME.BadgeBg
	stdBtn.BorderSizePixel = 0
	stdBtn.Text = "Стандарт"
	stdBtn.TextColor3 = THEME.SwitchOn
	stdBtn.Font = Enum.Font.GothamBold
	stdBtn.TextSize = 10
	stdBtn.AutoButtonColor = false
	stdBtn.Parent = speedRow

	local stdCorner = Instance.new("UICorner")
	stdCorner.CornerRadius = UDim.new(0, 5)
	stdCorner.Parent = stdBtn

	local speedValueBox = Instance.new("TextBox")
	speedValueBox.Size = UDim2.new(0, 62, 0, 22)
	speedValueBox.Position = UDim2.new(1, -70, 0.5, -11)
	speedValueBox.BackgroundColor3 = THEME.BadgeBg
	speedValueBox.BorderSizePixel = 0
	speedValueBox.Text = "Стандарт"
	speedValueBox.TextColor3 = THEME.TextMuted
	speedValueBox.Font = Enum.Font.GothamBold
	speedValueBox.TextSize = 10
	speedValueBox.ClearTextOnFocus = true
	speedValueBox.Parent = speedRow

	local valCorner = Instance.new("UICorner")
	valCorner.CornerRadius = UDim.new(0, 5)
	valCorner.Parent = speedValueBox

	local sliderTrack = Instance.new("Frame")
	sliderTrack.Size = UDim2.new(1, -152, 0, 6)
	sliderTrack.Position = UDim2.new(0, 76, 0, 13)
	sliderTrack.BackgroundColor3 = THEME.BadgeBg
	sliderTrack.BorderSizePixel = 0
	sliderTrack.Parent = speedRow

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = sliderTrack

	local sliderFill = Instance.new("Frame")
	sliderFill.Size = UDim2.new(0, 0, 1, 0)
	sliderFill.BackgroundColor3 = THEME.AccentCyan
	sliderFill.BorderSizePixel = 0
	sliderFill.Parent = sliderTrack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = sliderFill

	local sliderKnob = Instance.new("Frame")
	sliderKnob.Size = UDim2.new(0, 12, 0, 12)
	sliderKnob.Position = UDim2.new(0, -6, 0.5, -6)
	sliderKnob.BackgroundColor3 = THEME.TextMain
	sliderKnob.BorderSizePixel = 0
	sliderKnob.Parent = sliderTrack

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = sliderKnob

	local function syncSpeedVisuals()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		captureBaseWalkSpeed(hum)

		if tixCustomWalkSpeed == nil then
			speedValueBox.Text = "Стандарт"
			speedValueBox.TextColor3 = THEME.TextMuted
			stdBtn.TextColor3 = THEME.SwitchOn
			sliderFill.Size = UDim2.new(0, 0, 1, 0)
			sliderKnob.Position = UDim2.new(0, -6, 0.5, -6)
		else
			local spd = math.floor(tixCustomWalkSpeed)
			speedValueBox.Text = tostring(spd)
			speedValueBox.TextColor3 = THEME.AccentCyan
			stdBtn.TextColor3 = THEME.TextMuted
			local alpha = math.clamp((spd - TIX_SPEED_MIN_SLIDER) / (TIX_SPEED_MAX_SLIDER - TIX_SPEED_MIN_SLIDER), 0, 1)
			sliderFill.Size = UDim2.new(alpha, 0, 1, 0)
			sliderKnob.Position = UDim2.new(alpha, -6, 0.5, -6)
		end

		if activeTaskName == "AutoCollectTix" and hum then
			applyTixWalkSpeed(hum)
		end
	end

	local function setSpeedFromSliderX(absX)
		local trackPos = sliderTrack.AbsolutePosition.X
		local trackSize = math.max(1, sliderTrack.AbsoluteSize.X)
		local alpha = math.clamp((absX - trackPos) / trackSize, 0, 1)
		if alpha <= 0.01 then
			tixCustomWalkSpeed = nil
		else
			local rawVal = TIX_SPEED_MIN_SLIDER + alpha * (TIX_SPEED_MAX_SLIDER - TIX_SPEED_MIN_SLIDER)
			tixCustomWalkSpeed = math.floor(rawVal + 0.5)
		end
		syncSpeedVisuals()
	end

	stdBtn.MouseButton1Click:Connect(function()
		tixCustomWalkSpeed = nil
		syncSpeedVisuals()
	end)

	speedValueBox.FocusLost:Connect(function()
		local txt = (speedValueBox.Text or ""):lower():gsub("%s+", "")
		if txt == "" or txt == "стандарт" or txt == "standard" or txt == "std" or txt == "default" or txt == "0" then
			tixCustomWalkSpeed = nil
			syncSpeedVisuals()
			return
		end
		local num = tonumber(txt)
		if num and num > 0 then
			tixCustomWalkSpeed = math.clamp(math.floor(num), 1, 100)
		end
		syncSpeedVisuals()
	end)

	local draggingSlider = false
	local sliderHitBtn = Instance.new("TextButton")
	sliderHitBtn.Size = UDim2.new(1, 12, 1, 16)
	sliderHitBtn.Position = UDim2.new(0, -6, 0.5, -8)
	sliderHitBtn.BackgroundTransparency = 1
	sliderHitBtn.Text = ""
	sliderHitBtn.Parent = sliderTrack

	sliderHitBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = true
			setSpeedFromSliderX(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setSpeedFromSliderX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = false
		end
	end)

	syncSpeedVisuals()

	local isExpanded = false
	local expandTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	arrowBtn.MouseButton1Click:Connect(function()
		isExpanded = not isExpanded
		arrowBtn.Text = isExpanded and "^" or "v"
		local targetHeight = isExpanded and 122 or 38
		TweenService:Create(container, expandTweenInfo, { Size = UDim2.new(1, 0, 0, targetHeight) }):Play()
	end)
end

for index, world in ipairs(WORLDS_DATA) do
	local ws = worldSettings[world.name]
	createDualOptionExpandableRow(
		worldsPage,
		world.name,
		world.name,
		world.icon,
		index,
		ws.walkMode,
		ws.showPath,
		function(state)
			if state then
				startWorldFarm(world)
			else
				if activeTaskName == world.name then
					activeTaskName = nil
					farmSessionId += 1
					clearPathVisuals()
				end
			end
		end,
		function(setSw)
			local s = worldSettings[world.name]
			s.walkMode = not s.walkMode
			setSw(s.walkMode)
			if not s.walkMode and activeTaskName == world.name then
				clearPathVisuals()
			end
		end,
		function(setSw)
			local s = worldSettings[world.name]
			s.showPath = not s.showPath
			setSw(s.showPath)
			if not s.showPath and activeTaskName == world.name then
				clearPathVisuals()
			end
		end
	)
end

createExpandableTixRow(tixPage, 1)

createSimpleToggleRow(equipPage, "BestWeapon", "Equip Best Weapon", "⚔️", 1, false, false, function(state)
	autoBestWeaponEnabled = state
	if state then
		lastEquipCheckTime.BestWeapon = 0
		fireInventoryBestButton("BestWeapon")
	end
end)

createSimpleToggleRow(equipPage, "BestArmour", "Equip Best Armour", "🛡️", 2, false, false, function(state)
	autoBestArmourEnabled = state
	if state then
		lastEquipCheckTime.BestArmour = 0
		fireInventoryBestButton("BestArmour")
	end
end)

createSimpleToggleRow(equipPage, "ArmourAbility", "Auto Armour Ability", "✨", 3, false, false, function(state)
	autoArmourAbilityEnabled = state
	if state then
		triggerArmourAbilities()
	end
end)

createDualOptionExpandableRow(
	autoPage,
	"MegaAutoFarm",
	"Mega Auto Farm",
	"🔥",
	1,
	megaWalkMode,
	megaShowPath,
	function(state)
		if state then
			startMegaAutoFarm()
		else
			if activeTaskName == "MegaAutoFarm" then
				activeTaskName = nil
				farmSessionId += 1
				clearPathVisuals()
			end
		end
	end,
	function(setSw)
		megaWalkMode = not megaWalkMode
		setSw(megaWalkMode)
		if not megaWalkMode and activeTaskName == "MegaAutoFarm" then
			clearPathVisuals()
		end
	end,
	function(setSw)
		megaShowPath = not megaShowPath
		setSw(megaShowPath)
		if not megaShowPath and activeTaskName == "MegaAutoFarm" then
			clearPathVisuals()
		end
	end
)

createExpandableTixRefillRow(autoPage, 2)

createSimpleToggleRow(autoPage, "AutoRebirth", "Auto Rebirth", "🔄", 3, false, false, function(state)
	autoRebirthEnabled = state
	if state then
		lastRebirthCheckTime = 0
		triggerRebirth()
	end
end)

createSimpleToggleRow(miscPage, "AntiAFK", "Anti-AFK", "🛡️", 1, false, false, function(state)
	antiAfkEnabled = state
end)

createSimpleToggleRow(miscPage, "FPSBoost", "FPS Boost (Low GFX)", "⚡", 2, false, false, function(state)
	applyFpsBoost(state)
end)

createSimpleToggleRow(miscPage, "AntiKnockback", "Anti-Knockback", "⚓", 3, false, false, function(state)
	antiKnockbackEnabled = state
end)

createSimpleToggleRow(tixPage, "NoClip", "NoClip (Best: 50–70)", "👻", 2, false, false, function(state)
	noclipEnabled = state
	if not state then
		restoreCharacterCollide()
	end
end)

local resizeHandle = Instance.new("TextButton")
resizeHandle.Name = "ResizeHandle"
resizeHandle.Size = UDim2.new(0, 18, 0, 18)
resizeHandle.Position = UDim2.new(1, -18, 1, -18)
resizeHandle.BackgroundTransparency = 1
resizeHandle.Text = "+"
resizeHandle.TextColor3 = THEME.TextMuted
resizeHandle.Font = Enum.Font.GothamBold
resizeHandle.TextSize = 14
resizeHandle.ZIndex = 5
resizeHandle.Parent = mainFrame

resizeHandle.MouseEnter:Connect(function()
	resizeHandle.TextColor3 = THEME.AccentCyan
end)

resizeHandle.MouseLeave:Connect(function()
	resizeHandle.TextColor3 = THEME.TextMuted
end)

minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		savedHeight = mainFrame.Size.Y.Offset
		minimizeBtn.Text = "+"
		resizeHandle.Visible = false
		topBarPatch.Visible = false
		headerLine.Visible = false
		sidebar.Visible = false
		contentArea.Visible = false
		TweenService:Create(mainFrame, tweenInfo, { Size = UDim2.new(0, mainFrame.Size.X.Offset, 0, 38) }):Play()
	else
		minimizeBtn.Text = "-"
		resizeHandle.Visible = true
		topBarPatch.Visible = true
		headerLine.Visible = true
		sidebar.Visible = true
		contentArea.Visible = true
		TweenService:Create(mainFrame, tweenInfo, { Size = UDim2.new(0, mainFrame.Size.X.Offset, 0, savedHeight) }):Play()
	end
end)

local dragging, dragStart, startPos
local resizing, resizeStart, startSize

local MIN_SIZE = Vector2.new(340, 200)
local MAX_SIZE = Vector2.new(820, 620)

topBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
	end
end)

resizeHandle.InputBegan:Connect(function(input)
	if isMinimized then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		resizing = true
		resizeStart = input.Position
		startSize = mainFrame.Size
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		if dragging then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		elseif resizing then
			local delta = input.Position - resizeStart
			local newWidth = math.clamp(startSize.X.Offset + delta.X, MIN_SIZE.X, MAX_SIZE.X)
			local newHeight = math.clamp(startSize.Y.Offset + delta.Y, MIN_SIZE.Y, MAX_SIZE.Y)
			savedHeight = newHeight
			mainFrame.Size = UDim2.new(0, newWidth, 0, newHeight)
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
		resizing = false
	end
end)


-- =====================================================================
-- [МОДУЛЬ 10.1] ОПРЕДЕЛЕНИЕ УСТРОЙСТВА (ПК / ТЕЛЕФОН) И МОБИЛЬНЫЙ ТОГГЛ
-- =====================================================================
local camera = workspace.CurrentCamera
local viewportSize = camera and camera.ViewportSize or Vector2.new(1280, 720)

local isMobileDevice = UserInputService.TouchEnabled
	and (not UserInputService.KeyboardEnabled or viewportSize.X <= 820 or viewportSize.Y <= 520)

if isMobileDevice then
	mainFrame.Size = UDim2.new(0, 350, 0, 225)
	mainFrame.Position = UDim2.new(0.5, -175, 0.5, -112)
	savedHeight = 225
	keyBadge.Visible = false
end

local mobileToggleBtn = Instance.new("TextButton")
mobileToggleBtn.Name = "MobileNexusToggle"
mobileToggleBtn.Size = UDim2.new(0, 44, 0, 44)
mobileToggleBtn.Position = UDim2.new(0, 14, 0.5, -22)
mobileToggleBtn.BackgroundColor3 = THEME.HeaderBg
mobileToggleBtn.Text = "N"
mobileToggleBtn.TextColor3 = THEME.AccentCyan
mobileToggleBtn.Font = Enum.Font.GothamBold
mobileToggleBtn.TextSize = 18
mobileToggleBtn.AutoButtonColor = false
mobileToggleBtn.Visible = isMobileDevice
mobileToggleBtn.ZIndex = 20
mobileToggleBtn.Parent = screenGui

local mobileCorner = Instance.new("UICorner")
mobileCorner.CornerRadius = UDim.new(1, 0)
mobileCorner.Parent = mobileToggleBtn

local mobileStroke = Instance.new("UIStroke")
mobileStroke.Color = Color3.fromRGB(255, 255, 255)
mobileStroke.Thickness = 1.5
mobileStroke.Parent = mobileToggleBtn

local mobileGrad = Instance.new("UIGradient")
mobileGrad.Color = ACCENT_GRADIENT
mobileGrad.Rotation = 45
mobileGrad.Parent = mobileStroke

local mobDragging, mobDragStart, mobStartPos
mobileToggleBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		mobDragging = true
		mobDragStart = input.Position
		mobStartPos = mobileToggleBtn.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if mobDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - mobDragStart
		mobileToggleBtn.Position = UDim2.new(
			mobStartPos.X.Scale,
			mobStartPos.X.Offset + delta.X,
			mobStartPos.Y.Scale,
			mobStartPos.Y.Offset + delta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if mobDragging then
			local movedDist = (input.Position - mobDragStart).Magnitude
			mobDragging = false
			if movedDist < 8 then
				if not mainFrame.Visible then
					mainFrame.Visible = true
				else
					isMinimized = not isMinimized
					if isMinimized then
						savedHeight = mainFrame.Size.Y.Offset
						minimizeBtn.Text = "+"
						resizeHandle.Visible = false
						topBarPatch.Visible = false
						headerLine.Visible = false
						sidebar.Visible = false
						contentArea.Visible = false
						TweenService:Create(mainFrame, tweenInfo, { Size = UDim2.new(0, mainFrame.Size.X.Offset, 0, 38) }):Play()
					else
						minimizeBtn.Text = "-"
						resizeHandle.Visible = true
						topBarPatch.Visible = true
						headerLine.Visible = true
						sidebar.Visible = true
						contentArea.Visible = true
						TweenService:Create(mainFrame, tweenInfo, { Size = UDim2.new(0, mainFrame.Size.X.Offset, 0, savedHeight) }):Play()
					end
				end
			end
		end
	end
end)
-- ==================== КОНЕЦ СКРИПТА ====================
