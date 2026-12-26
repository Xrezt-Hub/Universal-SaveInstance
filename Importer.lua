--[[
    USSI - Universal SaveInstance
    Module: Importer
    Version: 1.0.0

    Reconstructs supported instances from USSI JSON.
]]

local Importer = {}

local HttpService = game:GetService("HttpService")

--------------------------------------------------
-- CONFIGURATION
--------------------------------------------------

Importer.Config = {
    MaxDepth = 100,
    MaxInstances = 10000,

    BlockedClasses = {
        Script = true,
        LocalScript = true,
        ModuleScript = true
    }
}

local instanceCount = 0

--------------------------------------------------
-- VALUE DECODER
--------------------------------------------------

local function decodeValue(value)
    if type(value) ~= "table" or not value.__type then
        return value
    end

    local kind = value.__type

    if kind == "Vector2" then
        return Vector2.new(value.X, value.Y)

    elseif kind == "Vector3" then
        return Vector3.new(value.X, value.Y, value.Z)

    elseif kind == "Color3" then
        return Color3.new(value.R, value.G, value.B)

    elseif kind == "UDim" then
        return UDim.new(value.Scale, value.Offset)

    elseif kind == "UDim2" then
        return UDim2.new(
            value.XScale,
            value.XOffset,
            value.YScale,
            value.YOffset
        )

    elseif kind == "CFrame" then
        return CFrame.new(table.unpack(value.Components))
    end

    return nil
end

--------------------------------------------------
-- PROPERTY RESTORATION
--------------------------------------------------

local AllowedProperties = {
    Name = true,
    Archivable = true,

    Anchored = true,
    CanCollide = true,
    CanTouch = true,
    CanQuery = true,

    Transparency = true,
    Reflectance = true,

    Size = true,
    Position = true,
    CFrame = true,
    Color = true,
    Material = true,
    Shape = true,
    Orientation = true,

    Text = true,
    TextSize = true,
    TextColor3 = true,
    BackgroundColor3 = true,

    Visible = true,
    Enabled = true,
    Value = true,

    MaxHealth = true,
    Health = true
}

local function restoreProperties(instance, properties)
    if type(properties) ~= "table" then
        return
    end

    for property, value in pairs(properties) do
        if AllowedProperties[property] then
            local decoded = decodeValue(value)

            if decoded ~= nil then
                pcall(function()
                    instance[property] = decoded
                end)
            end
        end
    end
end

--------------------------------------------------
-- INSTANCE RECONSTRUCTION
--------------------------------------------------

local function buildInstance(data, parent, depth)
    if type(data) ~= "table" then
        return nil
    end

    if depth > Importer.Config.MaxDepth then
        return nil
    end

    instanceCount += 1

    if instanceCount > Importer.Config.MaxInstances then
        error("USSI: Maximum instance limit reached")
    end

    local className = data.ClassName

    if type(className) ~= "string" then
        return nil
    end

    if Importer.Config.BlockedClasses[className] then
        return nil
    end

    local success, instance = pcall(function()
        return Instance.new(className)
    end)

    if not success or not instance then
        return nil
    end

    restoreProperties(instance, data.Properties)

    instance.Parent = parent

    if type(data.Children) == "table" then
        for _, childData in ipairs(data.Children) do
            buildInstance(childData, instance, depth + 1)
        end
    end

    return instance
end

--------------------------------------------------
-- IMPORT JSON STRING
--------------------------------------------------

function Importer.ImportJSON(json, parent)
    assert(type(json) == "string", "Expected JSON string")

    local success, project = pcall(function()
        return HttpService:JSONDecode(json)
    end)

    if not success then
        return false, "Invalid JSON: " .. tostring(project)
    end

    if type(project) ~= "table"
        or project.Format ~= "USSI"
        or type(project.Root) ~= "table" then

        return false, "Invalid USSI project format"
    end

    parent = parent or workspace

    instanceCount = 0

    local buildSuccess, result = pcall(function()
        return buildInstance(project.Root, parent, 1)
    end)

    if not buildSuccess then
        return false, tostring(result)
    end

    if not result then
        return false, "Could not reconstruct project root"
    end

    return true, result
end

--------------------------------------------------
-- IMPORT FROM FILE
--------------------------------------------------

function Importer.ImportFile(path, parent)
    if type(readfile) ~= "function" then
        return false, "readfile unavailable"
    end

    local success, contents = pcall(function()
        return readfile(path)
    end)

    if not success then
        return false, tostring(contents)
    end

    return Importer.ImportJSON(contents, parent)
end

--------------------------------------------------
-- MODULE EXPORT
--------------------------------------------------

print("[USSI] Importer module loaded")

return Importer
