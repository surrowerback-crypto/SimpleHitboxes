local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local LocalPlayer = Players.LocalPlayer

local enabled = true
local lastKeyTime = 0
local trackedParts = {}
local trackedMarkers = {}

local function updatePartVisuals(part, data)
 if not part or not part.Parent then
  return
 end

 local box = part:FindFirstChild("HitboxOutline")
 if enabled then
  if data.revealForm then
   part.Transparency = 0.55
   part.Material = Enum.Material.SmoothPlastic
   part.Color = data.color
   part.CastShadow = false
  end
  if box then
   box.Visible = true
  end
 else
  if data.revealForm then
   part.Transparency = data.origTransparency
   part.Material = data.origMaterial
   part.Color = data.origColor
  end
  if box then
   box.Visible = false
  end
 end
end

local function updateMarkerVisuals(marker, targetTransparency)
 if marker and marker.Parent then
  marker.Transparency = enabled and targetTransparency or 1
 end
end

local function toggleAll()
 enabled = not enabled
 for part, data in pairs(trackedParts) do
  updatePartVisuals(part, data)
 end
 for marker, targetTransparency in pairs(trackedMarkers) do
  updateMarkerVisuals(marker, targetTransparency)
 end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
 if gameProcessed then
  return
 end

 if input.UserInputType == Enum.UserInputType.Keyboard then
  if input.KeyCode == Enum.KeyCode.L then
   toggleAll()
  else
   lastKeyTime = tick()
  end
 end
end)

local function createMarkerPart(shape, size, color, transparency)
 local p = Instance.new("Part")
 p.Name = "DebugAbilityMarker"
 p:SetAttribute("ProcessedHitbox", true)
 p.Shape = shape
 p.Size = size
 p.Color = color
 p.Material = Enum.Material.SmoothPlastic
 p.Anchored = true
 p.CanCollide = false
 p.CanQuery = false
 p.CanTouch = false
 p.CastShadow = false
 p.Transparency = enabled and transparency or 1
 p.Parent = workspace
 trackedMarkers[p] = transparency
 p.Destroying:Connect(function()
  trackedMarkers[p] = nil
 end)
 return p
end

local function spawnAfterimage(part, color)
 if not enabled or not part or not part.Parent then
  return
 end
 local clone = Instance.new("Part")
 clone.Name = "DebugAbilityTrail"
 clone:SetAttribute("ProcessedHitbox", true)
 if part:IsA("Part") then
  clone.Shape = part.Shape
 end
 clone.Size = part.Size
 clone.CFrame = part.CFrame
 clone.Color = color
 clone.Material = Enum.Material.SmoothPlastic
 clone.Anchored = true
 clone.CanCollide = false
 clone.CanQuery = false
 clone.CanTouch = false
 clone.CastShadow = false
 clone.Transparency = 0.72
 clone.Parent = workspace
 Debris:AddItem(clone, 0.45)
end

local function trackAbilityVisuals(part, color)
 task.defer(function()
  if not part or not part.Parent then
   return
  end

  local startPos = part.Position
  local lastPos = startPos
  local lastTrailPos = startPos
  local maxDistPos = startPos
  local maxDist = 0
  local lastMoveTime = tick()

  local endPoint = createMarkerPart(Enum.PartType.Ball, Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(255, 200, 0), 0.3)
  endPoint.Position = startPos

  local connection
  connection = RunService.Heartbeat:Connect(function()
   local isDestroyed = (not part) or (not part.Parent)
   local isIdleTooLong = (tick() - lastMoveTime) > 1.2

   if isDestroyed or isIdleTooLong then
    connection:Disconnect()
    if endPoint and endPoint.Parent then
     endPoint.Position = maxDistPos
    end
    task.delay(2.5, function()
     if endPoint and endPoint.Parent then
      endPoint:Destroy()
     end
    end)
    return
   end

   local currentPos = part.Position
   if (currentPos - lastPos).Magnitude > 0.05 then
    lastMoveTime = tick()
    lastPos = currentPos
   end

   if (currentPos - lastTrailPos).Magnitude > 0.6 then
    spawnAfterimage(part, color)
    lastTrailPos = currentPos
   end
local distFromStart = (currentPos - startPos).Magnitude
   if distFromStart >= maxDist then
    maxDist = distFromStart
    maxDistPos = currentPos
   end
   endPoint.Position = currentPos
  end)
 end)
end

local function applyVisuals(part, color, revealForm, useOutline)
 local data = {
  color = color,
  revealForm = revealForm,
  origTransparency = part.Transparency,
  origMaterial = part.Material,
  origColor = part.Color
 }
 trackedParts[part] = data

 part.Destroying:Connect(function()
  trackedParts[part] = nil
 end)

 if useOutline and not part:FindFirstChild("HitboxOutline") then
  local box = Instance.new("SelectionBox")
  box.Name = "HitboxOutline"
  box.Adornee = part
  box.Color3 = color
  box.LineThickness = 0.03
  box.Transparency = 0.3
  box.Visible = enabled
  box.Parent = part
 end

 updatePartVisuals(part, data)
end

local function isCharacterBodyPart(part)
 local char = LocalPlayer.Character
 if not char then
  return false
 end
 if part == char.PrimaryPart or part.Name == "HumanoidRootPart" or part.Name == "Head" or part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso" then
  return true
 end
 if part:IsA("MeshPart") and (string.find(part.Name, "Arm") or string.find(part.Name, "Leg") or string.find(part.Name, "Hand") or string.find(part.Name, "Foot")) then
  return true
 end
 return false
end

local function processObject(part)
 if not part:IsA("BasePart") or part:GetAttribute("ProcessedHitbox") then
  return
 end

 if LocalPlayer.Character and part:IsDescendantOf(LocalPlayer.Character) then
  if isCharacterBodyPart(part) then
   return
  end
 end

 if part.Parent and part.Parent:FindFirstChildOfClass("Humanoid") then
  part:SetAttribute("ProcessedHitbox", true)
  if part.Name == "HumanoidRootPart" then
   applyVisuals(part, Color3.fromRGB(0, 120, 255), false, true)
  end
  return
 end

 if part.Transparency >= 0.85 and part.CanCollide == false then
  part:SetAttribute("ProcessedHitbox", true)
  local isAbility = (tick() - lastKeyTime) <= 1.2
  if isAbility then
   local abilityColor = Color3.fromRGB(235, 175, 130)
   applyVisuals(part, abilityColor, true, false)
   trackAbilityVisuals(part, abilityColor)
  else
   applyVisuals(part, Color3.fromRGB(0, 255, 100), false, true)
  end
 end
end

workspace.DescendantAdded:Connect(processObject)

if workspace.CurrentCamera then
 workspace.CurrentCamera.DescendantAdded:Connect(processObject)
end

for i, obj in ipairs(workspace:GetDescendants()) do
 processObject(obj)
end
